# Ayna: Privacy Policy

> **Draft: to be reviewed by a lawyer before publication.** Written from what
> the app's code does. It is not legal advice and has not been checked against
> any country's law.

Effective date: `[OWNER: date]`
Provider: Mohammad Amin Mashayekhan, `[OWNER: address]`
Contact: amin.mashayekhan@gmail.com

## In short

Ayna keeps everything it records on your device. It has no account, no server
and no analytics. The Android app has no network permission, so it cannot send
data over the internet. We (the provider) receive nothing about you or your
device.

## What Ayna records, and where it is kept

Only on your device:

- **Pictures of the screen**, taken at the interval you choose, only while you
  have switched capture on. They are stored encrypted (AES-256-GCM). On
  Android the key is held by the Android Keystore and does not leave the
  device. In the browser and on desktop the key is wrapped with a key derived
  from your PIN.
- **On Android, which app was in front and when**, read from Android's own
  usage record, if you grant "usage access" in system settings. Only app names
  and times are read, nothing inside the apps. This is shown to you inside the
  app.
- **Your settings** (interval, picture quality and size, how long to keep
  pictures, storage limit, language, theme, auto-lock time).
- **PIN-related data:** material derived from your PIN with a slow, salted
  function (PBKDF2), used to check it and, on desktop and in the browser, to
  unlock the picture key. **Your PIN itself is never stored.** If you set a
  pattern, the same applies to it. If you turn on fingerprint unlock on
  Android, the check is done by Android; Ayna does not receive or store your
  fingerprint.

## What Ayna does not do with it

- It does not upload, sync or share any of this.
- It has no account system, no analytics, no advertising and no third-party
  services or code that contacts a server.
- It does not log keystrokes or read what is inside other apps. Windows that an
  app marks as protected appear black in pictures; Ayna does not work around
  that.
- Backups and device-to-device transfer on Android exclude the app's data.

## Visibility

Ayna is designed to be seen while it records. On Android, the system shows its
screen-capture sign and Ayna shows a notification that cannot be switched off
while capture runs. In the browser, the browser shows its sharing sign. On
desktop, the app's window says capture is on. At first start Ayna asks you to
confirm that everyone who uses the device knows it is recorded. Please use it
only on your own device, or one whose user knows and agrees. Recording people
without their knowledge is against the law in many places.

## Permissions (Android) and why

| Permission | Purpose |
| --- | --- |
| Foreground service, type media projection | Capture runs as a foreground service with its notification. |
| Notifications | To show that notification. |
| Usage access (`PACKAGE_USAGE_STATS`), granted by you in system settings | To list which app was in front and when. |
| Run at device start | So the scheduled deletion of old pictures survives a restart. It deletes; it never starts capture. |
| Biometric | To unlock the app with a fingerprint, if you turn that on. |

Screen capture itself is permitted by you in Android's own dialog each time
you start capture. There is no internet permission.

## Retention and your control

- Pictures are deleted by themselves after the number of days you choose
  (default 7, up to 90), and the oldest are deleted first when they exceed the
  storage limit you set (default 2 GB).
- You can delete a picture, or all pictures, in the app at any time.
- "Reset the app" deletes every picture and the PIN.
- Uninstalling the app removes its data from the device (as Android does for
  app storage). In the browser, clearing the site's data removes it.
- A forgotten PIN cannot be recovered by us or by anyone; resetting deletes
  the pictures.
- Android's usage access can be withdrawn at any time in system settings.

## Diagnostics

"Copy diagnostics" in Settings puts a short technical log on your clipboard
when you press it. It contains no pictures and no app names. Ayna does not send
it anywhere; if you share it, that is your choice.

## Security, honestly

Pictures are encrypted at rest. The PIN keeps a person holding the device out
of the app. On Android it does not protect against someone who can run code as
the app on an unlocked device. On desktop and in the browser a short PIN can
be guessed on a copy of the app's files; a PIN of 8 or more digits makes that
impractical. No system is perfectly secure.

## Children

Ayna is not directed to children. `[OWNER: confirm age position]`

## Other platforms

The web version stores data in your browser's own storage for the site, on
your device. The Windows, Linux and macOS versions store data in the app's own
files on your computer. The same promises apply: nothing is sent anywhere by
the app. The web version is loaded from a web server, which, like any web
server, may keep ordinary access logs; `[OWNER: describe hosting and its logs
once decided]`.

## Changes

If this policy changes, the new version will be published with its date at
`[OWNER: policy URL]`.

## Your rights and jurisdiction

Because the provider receives no personal data, there is normally nothing to
access, correct or erase on our side; you control the data on your device.
Rights under local law and the governing jurisdiction: `[OWNER: jurisdiction
and lawyer's wording]`.
