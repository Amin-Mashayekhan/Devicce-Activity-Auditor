# Google Play listing: English (draft)

Draft for the owner. Nothing here is a filled-in store form.

## App name (max 30 characters)

```
Ayna: Open Screen Record
```

## Short description (max 80 characters)

```
An open record of your screen, kept on your device. No account, no upload.
```

## Full description (max 4000 characters)

```
Ayna keeps a visible record of your device's screen, on the device, behind your PIN.

IMPORTANT: THIS APP RECORDS THE SCREEN, AND IT SHOWS IT.
While capture is on, Android shows its own screen-capture sign in the status bar and Ayna shows a notification that cannot be turned off until you stop capture. Ayna has no hidden mode, no disguised icon and no way to record silently. Use it on your own device, or on a device whose user knows and agrees.

WHAT IT DOES
- Takes a picture of the screen at an interval you choose, only while you have switched capture on.
- Lists which apps were in front and for how long, from Android's own usage record, if you allow usage access in system settings.
- Seals the pictures on the device. Android's Keystore holds the key; a PIN keeps the app closed to whoever is holding the phone. You can add a fingerprint or a drawn pattern as a second way in.
- Deletes old pictures by itself after the number of days you choose (1 to 90), and when they take more room than the storage limit you set. You can delete everything yourself at any time.
- Works in English and Persian.

PRIVATE BY DESIGN
- Everything stays on the device. No account, no server, no upload.
- The Android app has no network permission.
- No analytics, no ads, no third parties.
- Backups and device-to-device transfer leave the app's data out.

HOW IT WORKS
1. Read what it records and confirm that everyone who uses the device knows.
2. Choose a PIN. A forgotten PIN cannot be recovered; the app can then only be reset, which deletes every picture.
3. Start capture. Android asks for permission to capture the screen and to show the notification. Say no to either and nothing is captured.

WHAT IT DOES NOT DO
- It does not hide, and cannot be hidden. No hidden or disguised icon, no silent capture.
- It does not upload, sync or share anything.
- It does not log keystrokes or read what you type.
- It does not read messages, calls, passwords or anything inside other apps. Windows that apps mark as protected (banking apps, password managers, protected video) appear black.
- It does not capture while the screen is off or the device is locked, and it does not restart by itself if Android ends the capture.
- It is not for spying on a partner, an employee or a child without their knowledge. Recording people without their knowledge is against the law in many places.

HONEST ABOUT LIMITS
- The PIN keeps a person holding the phone out of the app. It does not protect against someone who can run code as the app on an unlocked device.
- Android needs to be version 10 or newer.
- Android keeps its usage record for only a few days.
- Pictures use storage. The settings show an estimate before you start.

PERMISSIONS, AND WHY
- Screen capture (asked by Android each time you start): to take the pictures.
- Notifications: to show the notification that keeps capture visible, with a Stop button.
- Foreground service (media projection): so capture can run while you use other apps, with that notification showing.
- Usage access (you grant it in system settings): to list which apps were in front and when. Only times and app names are read, nothing inside the apps.
- Run at device start: so the deletion of old pictures keeps being scheduled after a restart. It deletes; it never starts a capture.
- Fingerprint: only to unlock the app, if you turn that on.

Ayna is also available as a web page and for desktop; those versions differ from Android and say so.

Ayna is the Turkish word for "mirror", from Persian āyene. Developer: Mohammad Amin Mashayekhan, amin.mashayekhan@gmail.com.
```

## Visible-recording disclosure (to show in the listing and in the first-start screen)

> Ayna records your screen. While capture is on, Android shows its
> screen-capture sign and Ayna shows a notification. It cannot record
> secretly. Use it only on a device you own or whose user knows and agrees.

## What it does not do

See the section of that name in the full description above.

## Permission explanations (for the listing and for review)

| Permission | Why |
| --- | --- |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PROJECTION` | Capture runs as a foreground service of type media projection, with a notification the user always sees. |
| `POST_NOTIFICATIONS` | To show that notification. Refusing it means capture does not start. |
| `PACKAGE_USAGE_STATS` | Reading which app was in front and when, shown on the "App use" screen. Granted by the user in system settings, never by a dialog. |
| `RECEIVE_BOOT_COMPLETED` | So the periodic deletion of expired pictures is still scheduled after a restart. It deletes; it never starts capture. |
| `USE_BIOMETRIC` | Unlocking the app with a fingerprint, if the user turns it on. |

There is no `INTERNET` permission in the release build. This was checked in
the merged release manifest on 2026-12-08 (`flutter build apk --release`):
the permissions are exactly the ones in the table above. Debug builds add
`INTERNET` for development tools only. Check again before each submission if
a plugin was added.

## Suggested screenshot captions (do not need to be literal; screenshots are not made)

1. "Before you start: what it records, and that everyone knows."
2. "Capture is on. The sign and the notification stay visible."
3. "Pictures, sealed on your device behind your PIN."
4. "Which apps were in front, and for how long."
5. "You choose the interval, how long to keep, and the storage limit."
6. "No account. No upload. No network permission."

## Category suggestion

Tools (alternatively Productivity). `[OWNER: decision]`. Avoid any category or
tags that suggest "parental control" or "spy", because the app is not built for
unknowing use.

## Notes for the owner: what Google Play will ask

Guidance only. These are declarations made in your name (`docs/owner-tasks.md`
section 3); check Google's current policy pages for the exact wording, which
changes.

1. **Foreground service type.** Declare `mediaProjection`. Be ready to
   explain, and to show in a short video if asked: the user starts capture,
   Android shows its own consent dialog, the notification stays on screen with
   a Stop button, and capture is never started in the background.
2. **Usage access (`PACKAGE_USAGE_STATS`).** A special permission: expect to
   justify it as a core feature ("list which app was in front"), say that the
   user grants it in system settings, that only app names and times are read,
   and that nothing leaves the device.
3. **Data safety form (derived from the code; verify against the release
   build).**
   - Data collected: none, in the sense that nothing is sent off the device by
     the app. No data shared with third parties.
   - Data processed on the device only: screen pictures (encrypted), app-usage
     times (read from the system), settings, PIN-derived key material.
   - Encryption in transit: not applicable, as there is no transmission.
   - Deletion: the user can delete pictures in the app, reset the app, or
     uninstall.
   - Whether Google treats on-device-only processing as "collected" is
     Google's definition: read it before answering.
4. **Policies on monitoring and stalkerware.** Play has specific rules for apps
   that monitor other people. Ayna is built to meet the usual conditions
   (visible, persistent notification, consent disclosure, no hiding), but
   read the current policy and answer the declaration yourself.
5. **Privacy policy URL.** Needed. Host `docs/legal/privacy-policy-en.md` (after
   lawyer review) at a public address you control. `[OWNER: URL]`
6. **Target audience and content rating.** Not for children. `[OWNER: decision]`
7. **Prominent disclosure.** The first-start screen already explains what is
   recorded and where it stays; check that it satisfies Google's current
   "prominent disclosure" wording for sensitive permissions.
8. **Listing details to supply:** developer name, contact email, website,
   country availability, price: all `[OWNER: ...]`.
