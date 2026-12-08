import 'dart:convert';
import 'dart:typed_data';

import 'package:auditor_lib/src/core/crypto/vault_cipher.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _key(int fill) => Uint8List.fromList(List.filled(32, fill));

final Matcher _damaged = throwsA(isA<DamagedEnvelopeException>());
final Matcher _locked = throwsA(isA<VaultLockedException>());

/// Layout overhead: magic, nonce, tag.
const int _overhead = 4 + 12 + 16;

void main() {
  late VaultKeyHolder keys;
  late AesGcmVaultCipher cipher;
  final plain = Uint8List.fromList(List.generate(300, (i) => (i * 7) % 256));

  setUp(() {
    keys = VaultKeyHolder()..set(_key(7));
    cipher = AesGcmVaultCipher(keys);
  });

  Uint8List flipped(Uint8List bytes, int index) =>
      Uint8List.fromList(bytes)..[index] ^= 0x01;

  test('seal then open gives the original bytes back', () async {
    final sealed = await cipher.seal(plain);
    expect(sealed.length, plain.length + _overhead);
    expect(await cipher.open(sealed), plain);
  });

  test('an empty capture survives the round trip', () async {
    final sealed = await cipher.seal(Uint8List(0));
    expect(await cipher.open(sealed), isEmpty);
  });

  test(
    'two seals of the same bytes differ, because the nonce is random',
    () async {
      final first = await cipher.seal(plain);
      final second = await cipher.seal(plain);
      expect(first, isNot(second));
      // The nonce itself differs, not only the ciphertext.
      expect(first.sublist(4, 16), isNot(second.sublist(4, 16)));
      expect(await cipher.open(first), plain);
      expect(await cipher.open(second), plain);
    },
  );

  test('the envelope starts with the magic DAA1', () async {
    final sealed = await cipher.seal(plain);
    expect(sealed.sublist(0, 4), ascii.encode('DAA1'));
    expect(AesGcmVaultCipher.magic, ascii.encode('DAA1'));
  });

  test('the plaintext does not appear in the envelope', () async {
    final marker = Uint8List.fromList(ascii.encode('MARKER-MARKER-MARKER'));
    final sealed = await cipher.seal(marker);
    expect(
      String.fromCharCodes(sealed).contains(String.fromCharCodes(marker)),
      isFalse,
    );
  });

  test('opening with a different key is a damaged envelope', () async {
    final sealed = await cipher.seal(plain);
    keys.set(_key(8));
    await expectLater(cipher.open(sealed), _damaged);
  });

  test('a truncated envelope is damaged', () async {
    final sealed = await cipher.seal(plain);
    // Shorter than magic + nonce + tag.
    await expectLater(cipher.open(sealed.sublist(0, 20)), _damaged);
    // Long enough, but the tag is cut.
    await expectLater(
      cipher.open(sealed.sublist(0, sealed.length - 1)),
      _damaged,
    );
    await expectLater(cipher.open(Uint8List(0)), _damaged);
  });

  test('an envelope with another magic is damaged', () async {
    final sealed = await cipher.seal(plain);
    final otherVersion = Uint8List.fromList(sealed)..[3] = 0x32; // "DAA2"
    await expectLater(cipher.open(otherVersion), _damaged);
  });

  test('one flipped byte anywhere after the magic is damaged', () async {
    final sealed = await cipher.seal(plain);
    // In the nonce, in the ciphertext, in the tag.
    for (final index in [
      4,
      15,
      16,
      100,
      sealed.length - 16,
      sealed.length - 1,
    ]) {
      await expectLater(
        cipher.open(flipped(sealed, index)),
        _damaged,
        reason: 'byte $index',
      );
    }
    // The untouched envelope still opens: the failures were the flips.
    expect(await cipher.open(sealed), plain);
  });

  test('without a key in the holder, seal and open say locked', () async {
    final sealed = await cipher.seal(plain);
    keys.clear();
    expect(keys.hasKey, isFalse);
    await expectLater(cipher.seal(plain), _locked);
    await expectLater(cipher.open(sealed), _locked);

    final neverUnlocked = AesGcmVaultCipher(VaultKeyHolder());
    await expectLater(neverUnlocked.seal(plain), _locked);
    // Locked wins over damaged: there is no key to judge the bytes with.
    await expectLater(neverUnlocked.open(Uint8List(3)), _locked);
  });
}
