# Checks that need a device

The automated suites cover the rules, the state and the screens with fakes.
This file is for what only a real system can show.

## End-to-end runs

Each runs a test *inside the real app* with the platform's real services
(`app/integration_test/`), from the `app/` folder. The verdict is printed and
is the tool's exit code.

**Windows** (everything is kept in a temporary folder):

```
dart run tool/e2e.dart windows integration_test/desktop_capture_test.dart
dart run tool/e2e.dart windows integration_test/app_flow_test.dart
```

**Android** (a test device or emulator; the app must be freshly installed,
the test refuses to run on an install that has data):

```
adb uninstall app.ayna
dart run tool/e2e.dart <device id> integration_test/app_flow_test.dart
```

When the test taps Start, Android asks two questions that only a person (or
`adb`) can answer: allow notifications, and start recording (from Android 14
the app asks for the entire screen only, so there is no choice to make).
Answer them on the device within ten minutes. To skip the questions on a test
device, install once, then:

```
adb shell pm grant app.ayna android.permission.POST_NOTIFICATIONS
adb shell appops set app.ayna PROJECT_MEDIA allow
```

`app_flow_test` goes through: disclosure, PIN typed twice, Start, a capture
stored and sealed (not a readable picture on disk, a non-blank picture when
opened), the pictures tab and the viewer, Stop, lock, a wrong PIN, the right
PIN, and that nothing was captured after Stop.

Why a tool instead of `flutter test -d`: the `integration_test` package has
an Android part that would be built into every debug build.

## By eye, per platform

Tick with the date and the device.

### Android

- [ ] First start shows the disclosure; nothing else is reachable.
- [ ] Start asks for notifications, then for screen sharing. "Don't allow"
      on either: capture stays off and the app says why.
- [ ] While capture is on: the status-bar sign and the notification are
      there; the notification's Stop ends the session.
- [ ] Captures go on with the app in the background and after the app is
      swiped away from recents.
- [ ] Screen off or device locked: no new captures.
- [ ] A protected window (for example a banking app) is black in the
      picture.
- [ ] Stopping sharing from the status bar: the app shows that the system
      ended the session.
- [ ] Restart the device: capture is off (it never starts by itself); old
      captures are still there and open.
- [ ] Set retention to the shortest time, wait: old captures disappear, also
      with the app closed.
- [ ] App use: without the permission the tab explains and opens the right
      settings page; with it, the list matches what was used.
- [ ] Fingerprint: offered only when enabled and enrolled; a wrong finger
      does not open; cancel returns to the PIN.
- [ ] Release build: the app's screens cannot be screenshotted and are blank
      in recents.
- [ ] Debug build, app open and unlocked, open recents: the app's card shows
      the plain cover with a lock, not the app's screens.
- [ ] Notifications for the app switched off in the system settings, then
      Start: no question appears, capture stays off, and the message says to
      allow notifications.
- [ ] Persian: layout is right-to-left, digits are Persian, nothing is cut
      off at the largest font size.
- [ ] `adb shell dumpsys package app.ayna | grep INTERNET`
      prints nothing.

### Browser (Chrome, Edge, Firefox)

- [ ] Start opens the browser's own sharing dialog; cancel leaves capture
      off.
- [ ] The tab title says capture is on; the browser's sharing sign is shown.
- [ ] "Stop sharing" in the browser's bar: the app shows that the session
      ended.
- [ ] Reload the page: locked; after the PIN the pictures are there.
- [ ] In the developer tools, the stored entries in IndexedDB are not
      readable pictures.
- [ ] A private window, or site data cleared: the app starts from the
      disclosure.

### Windows

- [ ] While capture is on the window title starts with ●; after Stop it
      does not.
- [ ] Minimise the window for a few intervals: note whether pictures go on
      (not yet checked; `docs/platforms.md` says so).
- [ ] Pictures show the whole primary screen at the set size.
- [ ] Closing the window ends capture; the next start is locked.

### Linux, macOS

Nothing here has been run by the author. Everything in "Windows" applies,
except the ● in the window title, which only Windows has, plus:

- [ ] Linux: with none of the screenshot tools installed, Start says that
      capture is not available.
- [ ] Linux on Wayland: note what the compositor allows.
- [ ] macOS: the Screen Recording permission is asked; before it is granted
      the pictures show only the desktop background.
- [ ] Linux: the window shows the Ayna icon (loaded from
      `data/app_icon.png` next to the executable); macOS: the Dock and menu
      bar say "Ayna" and show the new icon.

### Name and icons (any platform)

The icons are generated by `app/tool/make_brand_assets.dart` and were looked
at only as image files. On each device check:

- [ ] Android launcher: the adaptive icon is not cropped in circle, squircle
      and square masks; with themed icons on (Android 13+), the monochrome
      layer is used; the label under it is "Ayna" (in Arabic "آينا", in Persian "آینا").
- [ ] Android notification while capturing: the status-bar icon is the ring
      and dot, white, not a filled square.
- [ ] Windows: taskbar, Alt+Tab and the .exe in Explorer show the icon
      sharply at 100 % and 150 % scaling; the file's Properties say "Ayna".
- [ ] Browser: the tab shows the favicon; installing the page as an app
      uses the teal icon and the name "Ayna".

### Damaged or missing files (any platform; Android needs a debug build and `adb shell run-as`)

The documents are in the app's support folder (on Android
`files/` of the app; in the browser, IndexedDB).

- [ ] With pictures stored, move `passcodes.json` away and start the app: the
      problem screen appears, nothing else is reachable, nothing is deleted.
      "Try again" keeps the screen. Move the file back, "Try again": the lock
      screen, and the PIN opens the pictures.
- [ ] On the problem screen, "Delete everything and start over", then cancel:
      nothing is deleted. Again, and confirm: the pictures are gone and set-up
      starts.
- [ ] Replace `settings.json` with text that is not JSON and start: the
      notice says old pictures are not deleted until it is dismissed; restart
      the app: the notice is still there. Dismiss it: deletion by the
      settings runs again.
