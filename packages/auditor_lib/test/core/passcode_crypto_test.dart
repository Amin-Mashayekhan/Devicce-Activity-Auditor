import 'dart:convert';
import 'dart:typed_data';

import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // A small count keeps the tests fast; the algorithm is the same.
  final crypto = Pbkdf2PasscodeCrypto(iterations: 1000, inBackground: false);
  const secret = 'pin:1234';

  test(
    'seal then open with the right secret gives the same 32-byte key',
    () async {
      final vaultKey = crypto.newVaultKey();
      final slot = await crypto.seal(secret: secret, vaultKey: vaultKey);
      expect(slot.iterations, 1000);
      expect(slot.salt, hasLength(16));
      // Nonce, wrapped key, tag.
      expect(slot.wrappedKey, hasLength(12 + 32 + 16));

      final opened = await crypto.open(slot, secret);
      expect(opened, hasLength(32));
      expect(opened, vaultKey);
    },
  );

  test('a wrong secret opens nothing', () async {
    final slot = await crypto.seal(
      secret: secret,
      vaultKey: crypto.newVaultKey(),
    );
    expect(await crypto.open(slot, 'pin:1235'), isNull);
    expect(await crypto.open(slot, 'pattern:1234'), isNull);
    expect(await crypto.open(slot, ''), isNull);
  });

  test('two seals of the same secret have different salts', () async {
    final vaultKey = crypto.newVaultKey();
    final a = await crypto.seal(secret: secret, vaultKey: vaultKey);
    final b = await crypto.seal(secret: secret, vaultKey: vaultKey);
    expect(a.salt, isNot(b.salt));
    expect(a.wrappedKey, isNot(b.wrappedKey));
    expect(await crypto.open(a, secret), vaultKey);
    expect(await crypto.open(b, secret), vaultKey);
  });

  test('a slot survives toJson and fromJson through real JSON text', () async {
    final vaultKey = crypto.newVaultKey();
    final slot = await crypto.seal(secret: secret, vaultKey: vaultKey);
    final json = jsonDecode(jsonEncode(slot.toJson()));
    expect((json as Map)['kdf'], PasscodeSlot.kdfName);

    final restored = PasscodeSlot.fromJson(json);
    expect(restored, isNotNull);
    expect(restored!.salt, slot.salt);
    expect(restored.iterations, slot.iterations);
    expect(restored.wrappedKey, slot.wrappedKey);
    expect(await crypto.open(restored, secret), vaultKey);
  });

  test('a slot keeps the iteration count it was made with', () async {
    final vaultKey = crypto.newVaultKey();
    final old = await Pbkdf2PasscodeCrypto(
      iterations: 500,
      inBackground: false,
    ).seal(secret: secret, vaultKey: vaultKey);
    // Opened by an instance that makes new slots with another count.
    expect(old.iterations, 500);
    expect(await crypto.open(old, secret), vaultKey);
  });

  test('fromJson of anything that is not a slot gives null', () async {
    final good = (await crypto.seal(
      secret: secret,
      vaultKey: crypto.newVaultKey(),
    )).toJson();
    final junk = <Object?>[
      null,
      'slot',
      42,
      <Object?>[],
      <String, Object?>{},
      {...good, 'kdf': 'scrypt'},
      {...good}..remove('kdf'),
      {...good, 'salt': 12},
      {...good, 'salt': '!!! not base64 !!!'},
      {...good, 'iterations': 0},
      {...good, 'iterations': '1000'},
      {...good, 'wrappedKey': null},
      {...good, 'wrappedKey': '%%%'},
    ];
    for (final value in junk) {
      expect(PasscodeSlot.fromJson(value), isNull, reason: '$value');
    }
    // The good one does parse, so the nulls above are for the damage.
    expect(PasscodeSlot.fromJson(good), isNotNull);
  });

  test('a slot too short to hold nonce and tag opens nothing', () async {
    final slot = PasscodeSlot(
      salt: Uint8List(16),
      iterations: 1000,
      wrappedKey: Uint8List(20),
    );
    expect(await crypto.open(slot, secret), isNull);
  });

  test('newVaultKey gives 32 random bytes, different each time', () {
    final a = crypto.newVaultKey();
    final b = crypto.newVaultKey();
    expect(a, hasLength(32));
    expect(b, hasLength(32));
    expect(a, isNot(b));
  });

  test('derivation on a background isolate gives the same result', () async {
    final background = Pbkdf2PasscodeCrypto(iterations: 1000);
    expect(background.inBackground, isTrue);
    final vaultKey = background.newVaultKey();
    final slot = await background.seal(secret: secret, vaultKey: vaultKey);
    expect(await background.open(slot, secret), vaultKey);
    expect(await background.open(slot, 'pin:0000'), isNull);
    // The foreground path opens what the background path sealed.
    expect(await crypto.open(slot, secret), vaultKey);
  });
}
