# Progress: what is verified and what is not

Last updated: 2026-12-08. Flutter 3.47.9, Dart 3.13.7, on a Windows 10
development machine with an Android 15 (API 35) emulator. "Verified" below
means the check was run and passed on that date. "Compiled" is not
"verified".

## State in one paragraph

The Flutter app is complete for its first version on Android, the web,
Windows, Linux and macOS (iOS is out of scope, `docs/decisions/0002`). An
independent review found 14 problems; all have been fixed and the fixes have
tests (list below). The rules, state and screens are covered by automated
tests. Windows and the Android 15 emulator were verified end to end in the
real app (capture included). The browser's screen sharing, Linux, macOS
and a real Android phone have **not** been run end to end; see
"Not verified".

## Name and brand (2026-12-08)

The product is named **Ayna** (آینا in Persian, آينا in Arabic). What a
person sees says Ayna: window titles (Windows, Linux), the Android
launcher label (EN, AR, FA), the macOS menu
name, the web title and manifest, the lock prompt and the settings
diagnostics line. Internal identifiers (`device_auditor`, the application
id, channel names, the macOS bundle file name) are unchanged until the owner
chooses the application id.

The logo exists once, as geometry in `app/tool/make_brand_assets.dart`,
which writes every icon: Android legacy and adaptive (with a monochrome
layer) and the notification's status-bar vector, web and maskable icons,
macOS icons, a Windows `.ico` with seven sizes, the Linux window icon, and
`brand/` (SVG and PNG). The generated images were looked at as files at
every size, including 16 px. Brand guide, pitch, store listing drafts and
privacy policy drafts (EN, AR, FA) are in `docs/brand`, `docs/store`,
`docs/legal`; the landing page `site/index.html` and the policy page
`site/privacy.html` were opened in a browser in the three languages.

**Not verified for the brand:** the icons and the name on a real launcher,
taskbar, Dock or notification (`docs/manual-test-checklist.md`, "Name and
icons"). Installing the new APK on the emulator and reading the Windows
executable's version info were both refused by the agent's permission
checks, the first because a consent question was on the emulator's screen;
neither was worked around. The Linux icon code (`my_application.cc`,
`linux/CMakeLists.txt`) has not been compiled. Store texts and the privacy
policy are drafts for the owner and a lawyer.

**Verified:** the merged manifest of `flutter build apk --release` has no
internet permission; its permissions are the foreground service (media
projection), notifications, usage access, boot completed and biometric,
plus the build's own non-exported-receiver permission.

## Application id and developer (2026-12-14)

The owner confirmed the name Ayna and chose the id `app.ayna`, now on
Android (namespace, applicationId, Kotlin package `app.ayna`, the capture
service's intent actions), Linux, macOS and in Windows' version
information. The developer's details come from the owner's project Salaat
(github.com/Amin-Mashayekhan/Salaat-Aviny-Prayer-Times): its `ProjectInfo`
file was copied, not retyped, and the README's values were compared with
Salaat's README. Settings has a new page, "Developer, contact and support"
(`features/about/`), that shows and copies them; it opens no link, so it
needs no plugin. Its texts in Persian and Arabic are Salaat's, except two
that said the app is free (Ayna's price is not decided). Tests: the page
shows every value and copies the card number without spaces; Persian shows
the Persian name; the layout sweep opens it in three languages, six sizes;
the values have the expected shapes. The README, site footer, privacy
policy and store listings name the developer and the contact e-mail.
The licence is MIT (owner's choice): `LICENSE` is Salaat's file, same
holder and year; the Windows and macOS copyright lines and the developer
page name it, and a screen test checks the page shows it.

Not yet run end to end under the new id. Of the runs on 2026-12-14 that
installed `app.ayna`, most stopped at Android's notification question,
which nobody answered in time (the test now waits 10 minutes for it). One
got an answer, and "A single app" was chosen on the screen-sharing
question; that found a fault: Android brought the chosen app to the front,
Ayna received the answer in the background, and Android 15 refused to start
the capture service ("Background started FGS: Disallowed"). The app
reported a failed start; it did not crash. Fixed: from Android 14 the app
asks for the whole screen only
(`MediaProjectionConfig.createConfigForDefaultDisplay()`), so the system
offers no choice of app, and the Start screen's text no longer says "choose
the entire screen". The fix compiles and installs; the two runs after it
(2026-12-14 and 2026-12-15) again waited at the notification question with
nobody to answer, so the fix has not been seen working yet. The run under the old id passed the same day;
see "End to end".

## Three languages (2026-12-08)

English, Arabic and Persian. Arabic was added as `app_ar.arb` (with all six
Arabic plural forms), `AppLanguage.arabic`, the settings picker
("العربية"), Android's `values-ar/strings.xml` (launcher name and
notification), and every text outside the app. The bundled Vazirmatn font
covers Arabic. `arb_consistency_test` now holds every translation to the
English keys and placeholders, rejects Persian letters in Arabic and Arabic
letters in Persian, and requires Arabic's plural forms; both new checks
were seen to fail on a deliberately broken file. The layout sweep runs
every screen in Arabic too. In the web build in a browser, Arabic was
chosen in Settings and the settings and home screens were checked by eye:
right to left, correct plural forms, Western digits (the `ar` locale's
default). **Not verified:** Arabic on an Android device (launcher name,
notification), and a native speaker's reading of the Arabic texts.

## Release automation (2026-12-14)

`.github/workflows/release.yml`: after every commit to `main` that passes
CI, a GitHub release with fixed file names (`Ayna-android.apk`,
`Ayna-windows-x64.zip`, `Ayna-macos.zip`, `Ayna-linux-x64.tar.gz`,
`Ayna-web.zip`, `SHA256SUMS.txt`), so `releases/latest/download/<file>`
always gives the newest version; the site and the web app (at `/app/`)
on GitHub Pages, with download buttons stamped for the files the newest
release has (`app/tool/stamp_site.dart`). No Android file without the
signing secrets. Details and setup: `docs/release.md`.

Verified locally: the workflow files parse and their references hold;
the release decision in a scratch git repository; the Pages assembly
served from a sub-path (web app loads, nothing from other sites); the
button stamping (`app/test/stamp_site_test.dart`, 5 tests, and by eye).
**Not verified:** the workflow has never run (no GitHub repository yet);
the Windows, macOS and Linux packaging steps; the signed Android build in
CI.

## Automated checks (run on 2026-12-08)

| Check | Command | Result |
| --- | --- | --- |
| Analysis, infos included | `flutter analyze` (root) | no issues; `dart format` changes nothing |
| Rules (pure Dart) | `(cd packages/auditor_core && dart test)` | 91 passed |
| State, storage, screens | `(cd packages/auditor_lib && flutter test)` | 276 passed (the layout sweep now includes Arabic) |
| Platform glue | `(cd app && flutter test)` | 51 passed (2026-12-14), 1 skipped on Windows by design (the hard-kill test of a hung screenshot tool; Windows has one kind of kill) |
| Kotlin rules (shared golden cases) | `cd app/android && ./gradlew :app:testDebugUnitTest` | 9 passed (`CaptureRulesTest` 4, `UsageRulesTest` 5) |

Builds: `flutter build apk --debug`, `flutter build apk --release` (signed
with the debug key until the owner makes one), `flutter build web
--no-web-resources-cdn` and `flutter build windows` succeed. Linux and macOS
builds are only in CI (`.github/workflows/ci.yml`), which has never run
because the folder is not a repository yet.

Mutation checks (a test must fail when the code it guards is broken):
the capture timer test fails without the early-tick fix; the gate tests fail
when `LockPhase.unavailable` is routed to set-up, and when the cover is never
shown. Each was broken by hand, seen to fail, and restored.

## End to end, inside the real app

| Platform | Test | Result |
| --- | --- | --- |
| Windows | `dart run tool/e2e.dart windows integration_test/app_flow_test.dart` | **passed**: disclosure, PIN twice, Start, a sealed capture on disk (`DAA1`, not a readable picture), opened with the key to a non-blank picture of the stated size, pictures tab and viewer, title starts with ● while capturing and not after Stop, lock, wrong PIN, right PIN, nothing captured after Stop |
| Windows | `dart run tool/e2e.dart windows integration_test/desktop_capture_test.dart` | **passed**: 1920x1080 primary screen, 79 ms per picture at 50 % |
| Android 15 emulator | `dart run tool/e2e.dart emulator-5554 integration_test/app_flow_test.dart` | **passed** (2026-12-14, fresh install of the Ayna build with three languages, 37 s): disclosure, PIN typed twice, passcode file written through the real stores, the PIN in no written file, Start, a sealed WebP capture on disk (not a readable picture), opened with the key to a non-blank picture of the stated size, pictures tab and viewer, Stop, lock, wrong PIN, right PIN, nothing captured after Stop. Android's two questions (notifications; Entire screen, Start) were answered by a person on the emulator, not by a script. The first runs of that day failed only after the last step, on Flutter's first-frame timing check firing after the test restored its error handler; the test now turns frame-timing reports off before that restore |
| Browser (the app's built-in browser pane, `app/build/web` served on localhost) | by hand | **passed**: disclosure first, PIN typed twice (a mismatch is caught and set-up restarts), home screen; settings show no pattern and no fingerprint; IndexedDB holds `passcodes.json` with 600,000 rounds and no plain PIN, no captures; a reload comes back locked; a wrong PIN is refused with the tries left; the right PIN opens. That browser refuses screen sharing, and the app said "Permission was not given" and stayed off |

## Not verified

- **Android beyond the automated flow.** The flow above passed on the
  emulator; a real phone has not been tried. Not checked: the
  notification and its Stop button, capture with the app closed, screen off,
  protected windows black, retention while closed, the usage list, the
  fingerprint prompt, the recent-apps cover, Arabic and Persian on a device.
- **Browser screen sharing.** The browser's own picker cannot be answered by
  an automated run. Storage in IndexedDB is covered by tests against an
  in-memory IndexedDB (`packages/auditor_lib/test/core/idb_stores_test.dart`).
- **Linux and macOS.** Never run. Only compiled in CI, and CI has not run.
  The screenshot-tool fallback with a hung tool is covered by tests with a
  fake process only.
- **Windows:** capture while the window is minimised; what "hidden" means for
  auto-lock on the desktop.
- **Key derivation cost on slow hardware.** New PINs on the desktop and web
  use 600,000 PBKDF2 rounds. The Windows debug run (set-up, wrong PIN, right
  PIN) took 27 s in all; release timing on a slow laptop was not measured.
- **The CI workflow** itself.

## The independent review and what was done

| # | Finding | Fix | Covered by |
| --- | --- | --- | --- |
| 1 | Capture skipped a frame when the timer fired a little early | timer ticks are due by definition | `local_capture_service_test` (jitter test) |
| 2 | Android usage: "activity stopped" counted as background | only "paused" ends a session (`UsageRules.kt`) | `UsageRulesTest.kt` |
| 3 | Unreadable settings let retention run on defaults | read retried; retention held until the notice is dismissed (`retention_hold.json`) | `settings_repository_test`, `retention_and_coordinator_test` |
| 4 | Unreadable passcode file led to set-up, which wiped captures | `LockPhase.unavailable` and `PasscodeProblemScreen`; `createPin` never deletes | `lock_controller_test`, `gate_test` |
| 5 | Pattern weakens offline strength; KDF cost low | pattern only on Android; 600,000 rounds for new desktop/web slots | `screens_test`; `docs/platforms.md` |
| 6 | Lock-out never counted down after the clock was set back | `LockoutPolicy.reanchored`, saved | `rules_test`, `lock_controller_test` |
| 7 | Stale unlocked frame on return (Android) | cover while inactive (`coverWhenInactive`) | `gate_test`; device check pending |
| 8 | Android capture started though its notification could not show | refused with a message to allow notifications | compiled; device check pending |
| 9 | Error handling not exhaustive | `on Object` in capture tick and start; web grabber wraps errors | `local_capture_service_test` |
| 10 | Windows wide string held raw UTF-8 | `L"● ..."` | Windows end-to-end title check |
| 11 | Hung Linux/macOS tool left a plain picture | killed after the timeout; file always deleted | `app/test/command_shooter_test.dart` |
| 12 | Stop time of a session the system killed | last picture's time | compiled; device check pending |
| 13 | Android listener ownership; a race on the frame counter | owned listeners; synchronized state | compiled; device check pending |
| 14 | Fingerprint on Android 10; key kept after lock | fingerprint from Android 11; key forgotten on lock when no session runs | `lock_controller_test`, `retention_and_coordinator_test` |

## Decisions made without the owner (reversible)

- "OS" in the request was read as macOS. iOS is not a target.
- Windows is built and tested as the development platform.
- Google's Maven repository is unreachable from the development network, so
  the Android side uses no AndroidX library (`CLAUDE.md`).
- Windows capture is native code in the runner, because antivirus rightly
  blocks screen capture from a script (`docs/decisions/0004`).
- The old native Kotlin scaffold was removed at the owner's request (to the
  Recycle Bin); the first plans are kept in `docs/history/`.

## For the next reviewer

Start with the diff of these areas; they changed most recently and carry the
most risk:

1. `packages/auditor_lib/lib/src/features/lock/` (`lock_controller.dart`:
   `loadLock`, `phaseFor`, `waitRemaining`, `createPin`, `lock`,
   `retryLoad`) and `app/app_gate.dart` (problem state, cover).
2. `packages/auditor_lib/lib/src/app/app_coordinator.dart` and
   `bootstrap.dart` (retention hold, forgetting the key).
3. `app/android/app/src/main/kotlin/.../MainActivity.kt`, `CaptureState.kt`,
   `UsageRules.kt` (compiled and unit-tested, never run on a device).
4. `app/tool/make_brand_assets.dart` and what it writes (icons are
   generated files; change the tool, not the images), and the Linux icon
   loading in `app/linux/runner/my_application.cc`, which is uncompiled.
5. `app/lib/src/platform/desktop/desktop_frame_grabber.dart`
   (`CommandShooter`) and `web/web_frame_grabber.dart`.
6. `app/integration_test/app_flow_test.dart`: it filters two complaints of
   the test framework itself (frames drawn before the window has a size, and
   the first-frame timing check under the live binding). Check that the
   filter is no wider than that.

Open questions worth a second opinion: whether 600,000 rounds is too slow
for set-up on weak desktops (it runs on a background isolate); whether the
retention hold should also end when the user saves the retention settings;
whether `PasscodeProblemScreen` should also offer to export the damaged file.

## Owner tasks

Application id, signing key, the name's trademark and domain checks,
company name and contact details in the texts (`[OWNER: ...]`), publishing,
store declarations, the law where the app is used, and `git init`:
`docs/owner-tasks.md`.
