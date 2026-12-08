import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/crypto/passcode_crypto.dart';
import 'package:meta/meta.dart';

/// The stored passcode slots: one per kind of passcode the user has set.
///
/// Every slot wraps the same vault key. The PIN slot always exists once the
/// app is set up; it is the factor that cannot be lost to a broken sensor or
/// a forgotten drawing, so it can be neither removed nor replaced by another
/// kind.
@immutable
class PasscodeBook {
  const PasscodeBook(this.slots);

  /// Null when [json] is not a passcode document this version understands.
  static PasscodeBook? fromJson(Object? json) {
    if (json is! Map || json['version'] != currentVersion) return null;
    final stored = json['slots'];
    if (stored is! Map) return null;
    final slots = <PasscodeKind, PasscodeSlot>{};
    for (final kind in PasscodeKind.values) {
      final slot = PasscodeSlot.fromJson(stored[kind.name]);
      if (slot != null) slots[kind] = slot;
    }
    return slots.containsKey(PasscodeKind.pin) ? PasscodeBook(slots) : null;
  }

  static const int currentVersion = 1;

  static const PasscodeBook empty = PasscodeBook({});

  final Map<PasscodeKind, PasscodeSlot> slots;

  bool get isEmpty => slots.isEmpty;

  bool has(PasscodeKind kind) => slots.containsKey(kind);

  Set<PasscodeKind> get kinds => slots.keys.toSet();

  PasscodeBook withSlot(PasscodeKind kind, PasscodeSlot slot) =>
      PasscodeBook({...slots, kind: slot});

  PasscodeBook without(PasscodeKind kind) {
    assert(kind != PasscodeKind.pin, 'the PIN slot cannot be removed');
    return PasscodeBook({...slots}..remove(kind));
  }

  Map<String, Object?> toJson() => {
    'version': currentVersion,
    'slots': {
      for (final entry in slots.entries) entry.key.name: entry.value.toJson(),
    },
  };
}

/// The text a passcode is turned into before key derivation. The kind is part
/// of it, so the PIN `1234` and a pattern that happens to encode to the same
/// characters can never open each other's slot.
String passcodeSecret(PasscodeKind kind, String value) => '${kind.name}:$value';
