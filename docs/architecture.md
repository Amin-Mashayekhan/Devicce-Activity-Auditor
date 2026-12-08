# Architecture

Ayna (the project's working title was "Device Activity Auditor") is a visible, consent-based record of what happened
on a device: periodic pictures of the screen and, on Android, the system's
own list of which app was in front. Everything stays on the device, sealed,
behind the app's lock.

## Three packages, one direction

```
app  ──►  packages/auditor_lib  ──►  packages/auditor_core
```

| Package | Holds | May depend on |
| --- | --- | --- |
| `auditor_core` | The rules, as pure Dart: capture names, retention, settings limits, storage estimate, usage sessions, lock back-off, pattern rules. No Flutter, no I/O, no clock of its own. | Nothing but `meta`. |
| `auditor_lib` | Screens, state (Riverpod), settings and lock storage, the capture loop for platforms without a native service, encryption, and the **interfaces** to the operating system with in-memory fakes. No plugin with native code. | `auditor_core`, Flutter. |
| `app` | The runner. One file per platform builds the real implementations of the interfaces and hands them to the library. Native code lives here (`android/`, `windows/runner/`). | Both packages, plugins. |

A rule that can be wrong is in the core, where it is tested without a device.
A screen never asks "which operating system is this"; it asks the capability
table (`PlatformCapabilities`) and hides what does not exist.

## The interfaces to the system

All in `auditor_lib/lib/src/core/platform/`. Each has a fake that the tests
use and a real implementation per platform in `app/lib/src/platform/`.

| Interface | Android | Browser | Windows, Linux, macOS |
| --- | --- | --- | --- |
| `DocumentStore` (settings, passcodes) | files | IndexedDB | files |
| `CaptureVault` (sealed pictures) | files written by the native service, opened with a Keystore key | IndexedDB, AES-GCM with the PIN's key | files, AES-GCM with the PIN's key |
| `ScreenCaptureService` | native foreground service (MediaProjection) | `LocalCaptureService` + screen sharing | `LocalCaptureService` + desktop grabber |
| `RetentionService` | native job, also while the app is closed | while the page is open | while the app is open |
| `UsageSource` | `UsageStatsManager` | none | none |
| `BiometricGate` | system fingerprint prompt | none | none |

`app/lib/src/platform/entry_native.dart` and `entry_web.dart` are the only
places that know which implementation serves which platform.

## A capture is a file whose name is its record

```
cap1_<utcMillis>_<width>x<height>_q<quality>_s<scale>_b<bytes>.<ext>
```

There is no database and no index to drift from the files. Listing reads
names, never contents. Writing is atomic (temporary file, flush, rename), so
a crash leaves either a whole capture or a `.tmp` that the next start
removes. The format and the retention rule are pinned by reference cases in
`seed/golden/`, read by both the Dart tests and the Kotlin tests, because the
rule exists in both languages (see `docs/decisions/0003`).

## Time

Stored instants are UTC. Nothing calls `DateTime.now()`: Dart code reads
`clockProvider`, Kotlin code reads `AppClock`. A test
(`packages/auditor_lib/test/rules/clock_rule_test.dart`) fails the build if
that is broken. Durations that must survive a clock change (lock back-off,
auto-lock) treat a clock that went backwards as the worst case.

## The lock

`AppGate` sits above the navigator. While the gate is closed the whole app is
kept off stage, without focus and with its animations stopped, and the gate's
own screens are shown instead; no route of the app can be reached around it.
The PIN is typed on the app's own pad, never into a text field.

On the desktop and in the browser the PIN also *is* the key: PBKDF2 derives a
key from it that unwraps the vault key, so captures cannot be read without it.
On Android the key lives in the Android Keystore and the PIN is the gate of
the user interface (see `docs/decisions/0003` for why).

On the desktop and in the browser the unwrapped key stays in memory only
while it is needed: from an unlock until the app is locked, or, if a capture
session is running when it locks, until that session ends
(`LockController.lock`, `AppCoordinator`).

When the passcode file cannot be read, or is missing while pictures are
stored, the app neither starts a fresh set-up nor deletes anything: the gate
shows `PasscodeProblemScreen`, where the user can read the file again or
choose to delete everything (`LockPhase.unavailable`).

## When a file cannot be read

Reads of the small documents are tried three times (`readPatiently`), so a
file held for a moment by another program is not mistaken for a missing one.
If the settings still cannot be read, or are damaged, the app runs on the
defaults and deletion of old pictures is put on hold (`retention_hold.json`)
until the user dismisses the notice about it: run on the defaults, retention
could delete pictures the user chose to keep longer.

## What the app never does

No hidden or disguised icon, no capture without the system's own sign being
shown, no upload, no account, no network permission on Android, no reading of
other apps' protected screens. These are properties of the design, not
settings, and `docs/manual-test-checklist.md` checks them.
