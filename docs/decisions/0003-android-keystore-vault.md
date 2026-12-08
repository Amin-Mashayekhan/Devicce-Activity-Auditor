# 0003. On Android the capture key is kept by the Keystore, not derived from the PIN

Status: accepted, 2026-12.

## Context

On the desktop and in the browser the vault key is unwrapped with a key
derived from the PIN. Nothing can be sealed or opened until the PIN is typed,
and that is acceptable there: capture only runs while the app is open. A
session that is running when the app locks goes on, so the key stays in
memory until that session ends; with no session running, locking forgets the
key at once.

On Android the capture service runs for hours while the app is locked or
closed. If sealing needed the PIN's key, either capture would stop whenever
the app locked, or the key would have to be handed to the service and kept in
memory for as long as it runs, which defeats the point of deriving it.

## Decision

On Android the native service seals each capture itself (AES-256-GCM,
envelope `DAK1`) with a data key that is wrapped by a key in the Android
Keystore. The key never leaves the device and is never seen by Dart. Dart
lists and deletes the files and asks the native side to open one.

The PIN on Android is the gate of the user interface. This is also what makes
a fingerprint unlock possible there: there is no key that only the PIN could
produce.

## Consequences

- Capture, sealing and retention keep working while the app is locked.
- Someone who can run code as the app on an unlocked device could open the
  captures without the PIN. The PIN protects against a person holding the
  phone, not against a compromised device. `docs/platforms.md` states this.
- Retention and the capture name exist in Kotlin as well as Dart; both are
  pinned to `seed/golden/`.
- The fingerprint option is offered only where this design holds
  (`PlatformCapabilities.biometric`).
