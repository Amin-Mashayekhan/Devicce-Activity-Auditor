<img src="brand/ayna-icon.svg" alt="" width="96" align="right">

# Ayna

*An open record of your screen, kept on your device.*

Ayna ("mirror" in Turkish, from Persian آینه) is the product name; the project started as the
"Device Activity Auditor", and internal identifiers (`device_auditor`) keep
that name until the owner chooses the final application id.

## Download

Always the newest version, built from `main` (`docs/release.md`):

| Platform | Download |
| --- | --- |
| Android 10 or later | [Ayna-android.apk](../../releases/latest/download/Ayna-android.apk) |
| Windows 10 or later, 64-bit | [Ayna-windows-x64.zip](../../releases/latest/download/Ayna-windows-x64.zip) |
| macOS | [Ayna-macos.zip](../../releases/latest/download/Ayna-macos.zip) |
| Linux, 64-bit | [Ayna-linux-x64.tar.gz](../../releases/latest/download/Ayna-linux-x64.tar.gz) |
| Web | in the browser, from the project's GitHub Pages site at `/app/` |

All releases: [Releases](../../releases). The desktop builds are not
code-signed yet, so Windows and macOS warn before the first start.


A visible, consent-based record of what happened on a device: pictures of
the screen at an interval you choose and, on Android, the system's own list
of which app was in front. Everything is kept on the device, sealed, behind
a PIN. Nothing is uploaded; the Android app has no network permission.

It is for auditing your own device, or one whose user knows and agrees. It
never hides: the system's capture sign, a notification and the app's own
screens always show when capture is on. See `docs/owner-tasks.md` about the
law.

One Flutter code base for Android, the web, Linux and macOS, plus Windows for
development. The platforms are not equal and the app says so:
`docs/platforms.md`.

## Layout

```
packages/auditor_core   the rules, pure Dart
packages/auditor_lib    screens, state, storage, encryption, interfaces + fakes
app                     the runner: per-platform services and native code
seed/golden             reference cases shared by the Dart and Kotlin tests
docs                    architecture, decisions, platform notes, checklists
docs/history            the first plans, as the record of what was asked
brand                   logo and icon sources (SVG, PNG)
docs/brand, docs/store  brand guide, pitch, store listings (EN, FA)
docs/legal              privacy policy drafts (EN, FA)
site                    static landing page, no build
```

Start with `docs/architecture.md`. What has and has not been verified is in
`docs/PROGRESS.md`.

## Working on it

Flutter 3.47.9 (Dart 3.13.7). The three packages are one pub workspace:
dependencies and analysis are run from this folder, tests from each package.

```
flutter pub get
flutter analyze
(cd packages/auditor_core && dart test)       # the rules
(cd packages/auditor_lib && flutter test)     # state, storage, screens
(cd app && flutter test)                      # platform glue
```

After changing a text in `packages/auditor_lib/lib/l10n/*.arb`:

```
cd packages/auditor_lib && flutter gen-l10n
```

Run or build, from `app/`:

```
flutter run -d windows        # or chrome, linux, macos, an Android device
flutter build apk --debug
flutter build web --no-web-resources-cdn
```

Native tests of the rules that exist in Kotlin too, from `app/android/`
(after one `flutter build apk`, which creates the Gradle wrapper):

```
./gradlew :app:testDebugUnitTest
```

End-to-end, inside the real app with real storage and real capture, from
`app/`:

```
dart run tool/e2e.dart windows integration_test/app_flow_test.dart
```

`docs/manual-test-checklist.md` has the Android variant and what still has
to be checked by eye.

All app icons (Android, web, Windows, macOS, Linux) and the files in
`brand/` are drawn from one description of the logo. After changing it,
from `app/`:

```
dart run tool/make_brand_assets.dart
```

## Before a release

`docs/owner-tasks.md`: the application id is a placeholder, there is no
release signing key, and the name has not been checked for trademarks or
domains. All three are the owner's to decide. The same list, step by step
and in Persian: `docs/owner-steps-fa.md`.

The app speaks English, Arabic and Persian.
