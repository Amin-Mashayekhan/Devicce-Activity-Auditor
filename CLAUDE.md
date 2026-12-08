# Working agreement for this repository

Read `docs/architecture.md` first, then `docs/PROGRESS.md` for what is and is
not verified.

## What this app is, and is not

A visible, consent-based activity record kept on the device. Do not add, and
refuse requests for: a hidden or disguised icon, capture without the system's
own sign and the app's notification, any upload or sync of captures, key or
text logging, reading protected windows, or anything that makes the app
harder to notice or remove. The Android manifest has no network permission;
keep it that way.

## Rules the code keeps

- **Direction of dependencies:** `app` → `auditor_lib` → `auditor_core`. The
  core has no Flutter and no I/O. The library has no plugin with native code.
- **The system is behind interfaces** (`auditor_lib/lib/src/core/platform/`),
  each with a fake. Screens ask `PlatformCapabilities`, never the operating
  system's name.
- **One clock.** No `DateTime.now()`: Dart reads `clockProvider`, Kotlin
  reads `AppClock`. A test enforces it.
- **A rule that exists in two languages is pinned by `seed/golden/`.** Change
  the reference cases first, then both implementations
  (`CaptureFileName`/`RetentionPlanner` in Dart, `CaptureRules.kt` in Kotlin).
- **Settings are written only by a named method called from something the
  user did.** Never from a timer or from opening a screen.
- **Texts** live in `packages/auditor_lib/lib/l10n/*.arb`, in English,
  Arabic and Persian. Run `flutter gen-l10n` in that package after editing
  them. `test/rules/arb_consistency_test.dart` holds every translation to
  the English keys and placeholders, keeps Arabic and Persian letters
  apart (ي ك ة against ی ک), and wants all of Arabic's plural forms.
  A new language is a new `.arb` file, an `AppLanguage` value, an entry
  in that test, a `values-xx/strings.xml` on Android, and the layout
  sweep.

## Before saying something is done

```
flutter analyze                               # no issues, infos included
(cd packages/auditor_core && dart test)
(cd packages/auditor_lib && flutter test)
(cd app && flutter test)
```

and for anything that touches capture, storage or the lock, the end-to-end
run in `docs/manual-test-checklist.md`. Say what was run and what was not;
"compiled" is not "works". Linux and macOS cannot be run on the development
machine: say so instead of guessing.

## Habits that have bitten here

- Do not run `dart fix --apply`; it has damaged files in this repository. Fix
  lints by hand.
- Format only source folders (`lib`, `test`, `integration_test`, `tool`);
  `dart format app` walks into `build/` and fails.
- Google's Maven repository is not reachable from the development network.
  A new Android library from `androidx.*` or `com.google.*`, or a plugin
  with an Android part, will not download there. Prefer the platform's own
  APIs; that is why fingerprint and permissions use no AndroidX library and
  the end-to-end tests do not use the `integration_test` package.
- Do not capture the screen through a script host (PowerShell and the like);
  antivirus blocks it, rightly (`docs/decisions/0004`).

## Only the owner

Signing keys, the final application id, publishing, store forms, anything
that costs money, and deleting user data:
`docs/owner-tasks.md`.
