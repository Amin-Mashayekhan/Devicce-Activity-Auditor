import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

/// The vault key, wrapped by a key derived from one passcode. Any slot opens
/// the same vault key, so a PIN and a pattern can both exist and either one
/// can be changed without re-encrypting a single capture.
@immutable
class PasscodeSlot {
  const PasscodeSlot({
    required this.salt,
    required this.iterations,
    required this.wrappedKey,
  });

  /// Null when [json] is not a slot this version understands.
  static PasscodeSlot? fromJson(Object? json) {
    if (json is! Map) return null;
    final salt = json['salt'];
    final iterations = json['iterations'];
    final wrapped = json['wrappedKey'];
    if (json['kdf'] != kdfName ||
        salt is! String ||
        iterations is! int ||
        iterations < 1 ||
        wrapped is! String) {
      return null;
    }
    try {
      return PasscodeSlot(
        salt: base64Decode(salt),
        iterations: iterations,
        wrappedKey: base64Decode(wrapped),
      );
    } on FormatException {
      return null;
    }
  }

  static const String kdfName = 'pbkdf2-hmac-sha256/aes-256-gcm';

  final Uint8List salt;

  /// Stored with the slot, so the count can be raised for new slots without
  /// locking out the old ones.
  final int iterations;

  /// Nonce, ciphertext and tag of the wrapped vault key.
  final Uint8List wrappedKey;

  Map<String, Object?> toJson() => {
    'kdf': kdfName,
    'salt': base64Encode(salt),
    'iterations': iterations,
    'wrappedKey': base64Encode(wrappedKey),
  };
}

/// Makes and opens [PasscodeSlot]s.
abstract interface class PasscodeCrypto {
  /// A new random vault key.
  Uint8List newVaultKey();

  Future<PasscodeSlot> seal({
    required String secret,
    required Uint8List vaultKey,
  });

  /// The vault key, or null when [secret] is wrong.
  Future<Uint8List?> open(PasscodeSlot slot, String secret);
}

/// PBKDF2-HMAC-SHA256 to derive the wrapping key, AES-256-GCM to wrap.
///
/// What this does and does not protect: a four-digit PIN has ten thousand
/// possibilities, and no key derivation makes that many guesses expensive for
/// someone who has copied the files and can guess off the device. The
/// derivation slows such guessing; a long PIN is what defeats it. The app
/// says so where the PIN is chosen. On Android the captures are additionally
/// encrypted with a key held by the system's keystore, which cannot be
/// copied off the device.
class Pbkdf2PasscodeCrypto implements PasscodeCrypto {
  Pbkdf2PasscodeCrypto({
    this.iterations = defaultIterations,
    Random? random,
    this.inBackground = true,
  }) : _random = random ?? Random.secure();

  /// The cost of a new slot where the slot is what protects the captures
  /// (desktop and browser): the figure OWASP recommends for this derivation.
  /// Old slots keep the count they were made with, so changing it never
  /// locks anyone out.
  static const int defaultIterations = 600000;

  /// The cost where the captures are sealed by a key the system's keystore
  /// keeps (Android). The slot there guards the app's screens, not the
  /// captures, and a phone pays for every iteration in pure Dart at each
  /// unlock.
  static const int keystoreBackedIterations = 120000;

  static const int _saltLength = 16;
  static const int _keyLength = 32;

  final int iterations;

  /// Derive on a background isolate so the interface stays responsive. Tests
  /// switch this off, because they run on fake time and a real isolate never
  /// completes under it.
  final bool inBackground;

  final Random _random;
  final AesGcm _wrap = AesGcm.with256bits();

  @override
  Uint8List newVaultKey() => _randomBytes(_keyLength);

  @override
  Future<PasscodeSlot> seal({
    required String secret,
    required Uint8List vaultKey,
  }) async {
    final salt = _randomBytes(_saltLength);
    final wrappingKey = await _derive(secret, salt, iterations);
    final box = await _wrap.encrypt(
      vaultKey,
      secretKey: SecretKey(wrappingKey),
      nonce: _randomBytes(_wrap.nonceLength),
    );
    return PasscodeSlot(
      salt: salt,
      iterations: iterations,
      wrappedKey: box.concatenation(),
    );
  }

  @override
  Future<Uint8List?> open(PasscodeSlot slot, String secret) async {
    // Too short to hold a nonce and a tag: not a slot this code wrote.
    if (slot.wrappedKey.length <
        _wrap.nonceLength + _wrap.macAlgorithm.macLength) {
      return null;
    }
    final wrappingKey = await _derive(secret, slot.salt, slot.iterations);
    try {
      final box = SecretBox.fromConcatenation(
        slot.wrappedKey,
        nonceLength: _wrap.nonceLength,
        macLength: _wrap.macAlgorithm.macLength,
      );
      final key = await _wrap.decrypt(box, secretKey: SecretKey(wrappingKey));
      return Uint8List.fromList(key);
    } on SecretBoxAuthenticationError {
      return null;
    }
  }

  Future<Uint8List> _derive(String secret, Uint8List salt, int count) {
    final request = _DeriveRequest(secret, salt, count);
    return inBackground ? compute(_deriveKey, request) : _deriveKey(request);
  }

  Uint8List _randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }
}

class _DeriveRequest {
  const _DeriveRequest(this.secret, this.salt, this.iterations);

  final String secret;
  final Uint8List salt;
  final int iterations;
}

Future<Uint8List> _deriveKey(_DeriveRequest request) async {
  final kdf = Pbkdf2.hmacSha256(iterations: request.iterations, bits: 256);
  final key = await kdf.deriveKeyFromPassword(
    password: request.secret,
    nonce: request.salt,
  );
  return Uint8List.fromList(await key.extractBytes());
}
