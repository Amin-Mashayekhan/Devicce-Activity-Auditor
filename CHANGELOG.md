# Changelog

## 0.1.0 (not released)

First version of the Flutter app. It replaces an earlier native Kotlin
scaffold, which was removed (2026-12-08) at the owner's request; the Flutter
app keeps only the Kotlin and C++ that its platforms need.

- Pictures of the screen at a chosen interval, quality and size, with a
  storage estimate before you start.
  - Android: the system's screen projection in a foreground service, with
    the system's sign and a notification that has a Stop button.
  - Browser: the browser's own screen sharing, while the tab is open.
  - Windows, Linux, macOS: the primary screen, while the window is open.
- On Android, the list of which app was in front, from the system's usage
  log, with the user's permission.
- Captures are sealed on the device (AES-256-GCM) and deleted by age and by
  total size. On Android deletion also runs while the app is closed.
- A PIN, with an optional pattern and, on Android, an optional fingerprint.
  Waiting times after wrong tries, automatic lock when the app is out of
  sight. A forgotten PIN can only be answered by deleting everything.
- A disclosure at first start; capture never starts by itself.
- A "Developer, contact and support" page in Settings: the developer's
  name, GitHub, Telegram, e-mail and mobile, and two ways to support the
  project, each with a copy button. Nothing on it opens a link.
- Application id `app.ayna` on every platform.
- Android 14 and later offer only the whole screen when capture starts. Choosing
  "a single app" used to bring that app to the front and the capture then
  failed to start.
- Released under the MIT licence (`LICENSE`). The Vazirmatn font keeps its
  SIL Open Font License.
- English, Arabic and Persian (Arabic and Persian right to left), light and
  dark, phone to desktop layouts.
- No network use. The Android app has no network permission and is excluded
  from backups.

### Name and brand (before any release)

- The product is named Ayna (آینا). Window titles, the Android launcher
  name, the web page and manifest, the macOS menu name and the lock prompt
  say Ayna; internal identifiers are unchanged.
- New logo. Every platform's icon is generated from one description of it
  (`app/tool/make_brand_assets.dart`): an Android adaptive icon with a
  monochrome layer, web and maskable icons, a Windows icon with seven sizes,
  macOS icons, a Linux window icon, and the notification's status-bar icon.
- Brand guide, pitch, store listing drafts and privacy policy drafts in
  English and Persian, and a static landing page (`site/`).

### Releases (before any release)

- Every commit to main that passes CI publishes a GitHub release for
  Android, Windows, macOS, Linux and the web, with file names that never
  change, so "latest" links always give the newest version; the site and
  the web app are deployed to GitHub Pages (`docs/release.md`).

### Changes after the independent review (before any release)

- Capture no longer skips a frame when the timer fires a little early.
- Unexpected errors while taking a picture count as a failed picture instead
  of escaping; an unexpected error at start answers "failed".
- On Android, "activity stopped" in the usage log no longer counts as the app
  going to the background (only "paused" does).
- A settings file that cannot be read no longer lets retention run on the
  default settings: deletion waits until the user dismisses the notice.
- A passcode file that cannot be read, or captures without a passcode file,
  lead to a screen that offers to read again or to delete everything; a new
  PIN never silently deletes or opens old captures.
- The wait after wrong tries counts down again after the clock was set back.
- New PINs on the desktop and in the browser use 600,000 PBKDF2 rounds; the
  pattern is offered only on Android.
- The vault key is forgotten when the app locks with no capture running.
- Android: capture does not start when its notification could not be shown;
  the stop time of a session the system ended is the time of its last
  picture; fingerprint is offered only from Android 11.
- On Android the app covers its screens while it is not in front.
- Linux and macOS: a screenshot tool that hangs is killed, and its picture
  file is always deleted.
- Windows: the window title starts with ● while capturing.
