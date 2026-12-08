# Platforms: what each one can do

The app does not pretend the platforms are equal. This table is the same one
the code uses (`PlatformCapabilities`); a screen shows only what its platform
has.

| | Android | Browser | Windows | Linux | macOS |
| --- | --- | --- | --- | --- | --- |
| Pictures of the screen | yes, whole screen | what the user picks to share | primary screen | primary screen | primary screen |
| Captures while the app is closed | yes (foreground service) | no (tab must be open) | no (window must be open) | no | no |
| The system shows that capture is on | status-bar sign and notification | the browser's sharing sign | the window title starts with ● and the home screen says so | the app's home screen | the app's home screen |
| List of app use | yes, with the user's permission | no | no | no | no |
| Expired captures deleted while closed | yes | at the next start | at the next start | at the next start | at the next start |
| Fingerprint unlock | yes | no | no | no | no |
| A drawn pattern as a second way in | yes | no | no | no | no |
| What protects the pictures on disk | Android Keystore | the PIN (PBKDF2, 600,000 rounds) | same | same | same |
| Captures readable without the PIN | no for a person; see below | no | no | no | no |
| Picture format | WebP | WebP (JPEG where unsupported) | JPEG | JPEG | JPEG |

## Android

- Android 10 or newer.
- Starting capture asks two things, both from the system: permission to show
  the notification, and consent to share the screen. Refusing either means
  nothing is captured. The notification cannot be turned off while capture
  runs; it is how the session stays visible and it has a Stop button.
- Nothing is captured while the screen is off or the device is locked.
- Apps that mark their windows as protected (banking apps, password managers,
  DRM video) appear black. The app does not work around that.
- The system ends screen sharing on its own in some situations (another app
  starts sharing, the user stops it from the status bar, and on recent
  versions when the device is locked). The app then shows that capture has
  stopped and why; it does not restart by itself, because restarting needs
  the user's consent again.
- The capture key is kept by the Android Keystore. The PIN keeps a person
  holding the phone out of the app. It does not protect against someone who
  can run code as the app on an unlocked device
  (`docs/decisions/0003-android-keystore-vault.md`).
- No network permission. Backups and device-to-device transfer exclude the
  app's data.
- A release build keeps the app's own screens out of screenshots and the
  recent-apps picture (`FLAG_SECURE`). A debug build does not, so that it can
  be tested. In both, the app also covers its screens with a plain surface
  while it is not in front (`PlatformCapabilities.coverWhenInactive`);
  whether that cover is what the recent-apps picture shows in a debug build
  has not been checked on a device.

## Browser

- Needs a browser with screen sharing (`getDisplayMedia`), on a secure page
  (`https` or `localhost`). Desktop Chrome, Edge and Firefox have it; phone
  browsers mostly do not.
- The user chooses what is shared each time capture starts. The app cannot
  choose for them and cannot remember the choice.
- Browsers slow down timers in tabs that are not in front. With the tab in
  the background, pictures may be taken less often than the setting says.
- Everything is stored in this browser's IndexedDB for this site. Clearing
  site data deletes it. The browser may refuse to store more when its quota
  is reached; the session then stops and says the storage is full.

## Windows

- The primary screen is read by the app's own native code
  (`docs/decisions/0004-windows-capture-in-the-runner.md`).
- Capture runs while the app is open, also while it is locked. Whether it
  goes on while the window is minimised has not been checked.
- While capturing, the window title starts with ● (set by the runner over
  the `device_auditor/desktop` channel).

## The PIN on the desktop and in the browser

There the PIN is what protects the pictures on disk: the key that opens them
is wrapped with a key derived from the PIN (PBKDF2-HMAC-SHA256, 600,000
rounds for a new PIN). That makes each guess slow, but it cannot make a short
PIN strong. Someone who copies the app's files can try all 10,000 four-digit
PINs off the device in little time. A PIN of 8 or more digits is what makes
that impractical. For the same reason a drawn pattern is not offered there:
it has fewer possibilities than a long PIN and would become the weak point.

The wait after wrong tries only slows someone typing into the app; it does
not apply to someone guessing on a copy of the files.

The automatic lock follows the app going out of sight (the system's
"hidden" state: minimised, another tab in front). There is no lock after a
time without use while the app stays in front; on a shared computer, lock it
by hand or close it. Which desktop actions count as "hidden" is the
system's choice; it has not been checked by eye on any desktop.

## Linux (compiled by CI, not run by the author)

- The picture comes from a screenshot tool that must be installed. The app
  looks for, in this order: `grim` (Wayland only), `maim`, `import`
  (ImageMagick), `scrot`, `gnome-screenshot`, `spectacle`. With none of them
  capture cannot start and the app says so.
- On Wayland, what a tool may capture depends on the compositor. GNOME on
  Wayland may show its own prompt or refuse.
- A native implementation through the desktop portal (PipeWire) would be
  better and is listed as future work.

## macOS (compiled by CI, not run by the author)

- The picture comes from the system's `screencapture` tool.
- The app is not sandboxed (`macos/Runner/*.entitlements`), because a
  sandboxed app cannot read the screen. It therefore cannot be distributed
  through the Mac App Store as it is.
- macOS asks the user for the Screen Recording permission the first time.
  Until it is granted the pictures show only the desktop background.
- A native implementation with ScreenCaptureKit would be better and is
  listed as future work.

## iOS

Not a target (`docs/decisions/0002-platform-scope.md`).
