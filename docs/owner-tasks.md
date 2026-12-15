# Tasks only the owner does

These are decisions or actions that cannot be undone, cost money, or speak
for you in public. No agent or script in this repository does them.

## 1. Application id: chosen, `app.ayna` (2026-12-14)

The owner chose `app.ayna`. It is in:

- `app/android/app/build.gradle.kts` (`namespace`, `applicationId`)
- the folder `app/android/app/src/main/kotlin/app/ayna/` and the `package`
  line of the files in it (and the same under `src/test/`)
- `app/linux/CMakeLists.txt` (`APPLICATION_ID`)
- `app/macos/Runner/Configs/AppInfo.xcconfig` (`PRODUCT_BUNDLE_IDENTIFIER`)
  and `Runner.xcodeproj` (the tests' bundle id)

Once an app is published under an id, the id cannot be changed; a new id is a
new app to every store and every device. Before the first upload, check that
no store already has an app under `app.ayna`. The internal Dart package name
(`device_auditor`) and its channel names are not shown anywhere and stay.

The developer's name, contact and support details (taken from the owner's
project Salaat) are in one file,
`packages/auditor_lib/lib/src/features/about/domain/project_info.dart`, and
in the README, the site, the privacy policy and the store listings. Still
open: an address and jurisdiction, a domain and the policy's date.

Licence: MIT, as the owner chose (2026-12-14). `LICENSE` is Salaat's file,
same holder and year. The Windows and macOS copyright lines and the app's
"Developer, contact and support" page say so. The bundled Vazirmatn font
keeps its SIL Open Font License (`packages/auditor_lib/assets/fonts/OFL.txt`).

## 1a. Confirm the name and the brand

The product is called **Ayna** (آینا), with a logo, colours and texts in
`brand/`, `docs/brand/`, `docs/store/` and `site/`. Nothing has been checked
outside this folder:

- Search trademarks for the name in each country you plan to sell in, in the
  app's category (software, class 9), and in the stores (Google Play, the
  Mac App Store) for apps with the same or a confusable name.
- Choose and buy a domain, and the company or legal name that appears in the
  privacy policy, the store listing and the site (marked `[OWNER: ...]`).
- The privacy policy is a draft; have it read by a lawyer for the places
  where the app is offered.
- Have a native speaker read the Arabic texts: the app
  (`packages/auditor_lib/lib/l10n/app_ar.arb`), the store listing, the
  privacy policy and the site. Arabic speakers do not hear "mirror" in
  the name, and «أينا» (with hamza) is an ordinary word for "which of us";
  check that «آينا» reads well where you sell.
- A step-by-step list of everything left to you, in Persian:
  `docs/owner-steps-fa.md`.
- If you choose another name: the visible name is in
  `packages/auditor_lib/lib/l10n/app_*.arb` (`appTitle`,
  `lockBiometricReason`), `app/android/app/src/main/res/values*/strings.xml`,
  `app/windows/runner/flutter_window.h` and `Runner.rc`,
  `app/linux/runner/my_application.cc`, `app/macos/Runner/Info.plist`,
  `app/web/index.html` and `manifest.json`, and the settings screen's
  diagnostics line. The macOS bundle file is still `device_auditor.app`
  (`PRODUCT_NAME`); rename it together with the application id.

## 2. Create and keep the Android signing key

A release is signed with a key only you hold. Whoever has the key can publish
updates as you; if it is lost, the app can never be updated again under the
same id.

1. Create it on your own machine with `keytool` (Android's documentation:
   "Sign your app"). Keep it outside this folder.
2. Keep two offline copies of the key file and its passwords.
3. Put the path and passwords in `app/android/key.properties`. That file and
   every `*.jks` / `*.keystore` are ignored by git on purpose.
4. Until then, `flutter build apk --release` signs with the debug key, which
   is good for trying a release build and for nothing else.

## 3. Publishing

GitHub releases and the Pages site are published by
`.github/workflows/release.yml` once you have set it up
(`docs/release.md`): pushing to `main` is then the act of publishing.

Uploading to a store, filling in its forms (including the declarations a
store asks of an app that captures the screen), choosing countries and
prices, and pressing "publish" are yours. Read the store's policy on
monitoring apps first: the app is built to meet the usual conditions (it is
visible, it asks consent, it shows a persistent notification, it does not
hide), but the declaration is made in your name.

## 4. The law where the app is used

Recording a device that another adult uses, without their knowledge, is
illegal in many places. The app is made for a person auditing their own
device, or a device whose user knows and agrees. It shows a disclosure at
first start and never hides. Whether a particular use is lawful is your
responsibility, not something the software can decide.

## 5. Things that delete data for good

- "Delete all pictures" and "Forgot PIN" inside the app are done by the user
  of the app, behind a confirmation.
- The old native scaffold was removed at your request on 2026-12-08 (sent
  to the Windows Recycle Bin, so it can be restored until the bin is
  emptied). The first plans are kept in `docs/history/` as the record of
  what was asked; removing them is your call.

## 6. Turning this folder into a repository

The folder is not under version control yet. `git init`, the first commit
and creating a remote are left to you, or ask for them explicitly.
