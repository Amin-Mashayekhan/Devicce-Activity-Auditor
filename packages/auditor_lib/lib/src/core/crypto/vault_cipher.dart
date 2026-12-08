import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Holds the key that encrypts captures, in memory only, between the moment
/// the user unlocks the app and the end of the process.
///
/// One instance is shared by the lock controller, which fills it, and the
/// vault's cipher, which reads it. The key is never written anywhere in the
/// clear: on disk it exists only wrapped by a key derived from the passcode.
class VaultKeyHolder {
  SecretKey? _key;

  bool get hasKey => _key != null;

  SecretKey? get key => _key;

  void set(List<int> keyBytes) => _key = SecretKey(List.unmodifiable(keyBytes));

  void clear() => _key = null;
}

/// The app has not been unlocked in this run, so there is no key.
class VaultLockedException implements Exception {
  const VaultLockedException();

  @override
  String toString() => 'VaultLockedException';
}

/// Stored bytes that are not a sealed envelope of this app, or that fail
/// authentication (damaged, or sealed with another key).
class DamagedEnvelopeException implements Exception {
  const DamagedEnvelopeException(this.detail);

  final String detail;

  @override
  String toString() => 'DamagedEnvelopeException($detail)';
}

/// Encrypts and decrypts the bytes of one capture.
abstract interface class VaultCipher {
  /// Throws [VaultLockedException] when there is no key.
  Future<Uint8List> seal(Uint8List plain);

  /// Throws [VaultLockedException] or [DamagedEnvelopeException].
  Future<Uint8List> open(Uint8List sealed);
}

/// AES-256-GCM with a fresh random nonce per capture.
///
/// Stored layout: the four bytes `DAA1`, the 12-byte nonce, the ciphertext,
/// the 16-byte authentication tag. The leading bytes name the layout and its
/// version; a change of layout gets a new tag and this class keeps reading
/// the old one.
class AesGcmVaultCipher implements VaultCipher {
  AesGcmVaultCipher(this._keys);

  static const List<int> magic = [0x44, 0x41, 0x41, 0x31]; // "DAA1"

  final VaultKeyHolder _keys;
  final AesGcm _algorithm = AesGcm.with256bits();

  @override
  Future<Uint8List> seal(Uint8List plain) async {
    final key = _keys.key;
    if (key == null) throw const VaultLockedException();
    final box = await _algorithm.encrypt(plain, secretKey: key);
    final body = box.concatenation();
    return Uint8List(magic.length + body.length)
      ..setRange(0, magic.length, magic)
      ..setRange(magic.length, magic.length + body.length, body);
  }

  @override
  Future<Uint8List> open(Uint8List sealed) async {
    final key = _keys.key;
    if (key == null) throw const VaultLockedException();
    final minimum =
        magic.length +
        _algorithm.nonceLength +
        _algorithm.macAlgorithm.macLength;
    if (sealed.length < minimum) {
      throw const DamagedEnvelopeException('too short');
    }
    for (var i = 0; i < magic.length; i++) {
      if (sealed[i] != magic[i]) {
        throw const DamagedEnvelopeException('unknown layout');
      }
    }
    final box = SecretBox.fromConcatenation(
      Uint8List.sublistView(sealed, magic.length),
      nonceLength: _algorithm.nonceLength,
      macLength: _algorithm.macAlgorithm.macLength,
    );
    try {
      final plain = await _algorithm.decrypt(box, secretKey: key);
      return plain is Uint8List ? plain : Uint8List.fromList(plain);
    } on SecretBoxAuthenticationError {
      throw const DamagedEnvelopeException('authentication failed');
    }
  }
}
