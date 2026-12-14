# Releases and download links

`.github/workflows/release.yml` publishes Ayna after every commit to `main`
that passes CI (`.github/workflows/ci.yml`). Nobody has to tag or upload
anything by hand.

## What a release contains

| File | What it is |
| --- | --- |
| `Ayna-android.apk` | Android 10 or later. Only when the signing secrets are set (below). |
| `Ayna-android.aab` | The same, as the bundle Google Play wants. |
| `Ayna-windows-x64.zip` | Folder `Ayna\` with `Ayna.exe`; unzip and run. |
| `Ayna-macos.zip` | `Ayna.app`. |
| `Ayna-linux-x64.tar.gz` | Folder `Ayna/` with the `ayna` executable. |
| `Ayna-web.zip` | The web app, for hosting at the root of any HTTPS site. |
| `SHA256SUMS.txt` | Checksums of all of the above. |

The names never change, so these links always give the newest version:

```
https://github.com/<owner>/<repo>/releases/latest/download/Ayna-android.apk
https://github.com/<owner>/<repo>/releases/latest/download/Ayna-windows-x64.zip
https://github.com/<owner>/<repo>/releases/latest/download/Ayna-macos.zip
https://github.com/<owner>/<repo>/releases/latest/download/Ayna-linux-x64.tar.gz
```

and the web app runs without installing at
`https://<owner>.github.io/<repo>/app/` (GitHub Pages), next to the landing
page at `https://<owner>.github.io/<repo>/`. The landing page's download
buttons are turned into these links when the site is deployed, for the
files the newest release really has (`app/tool/stamp_site.dart`); a file
that is missing keeps its "Coming soon" button.

## How it runs

1. `ci` passes on a push to `main`.
2. `release` starts (`workflow_run`). Job `plan` reads the version from
   `app/pubspec.yaml` (`0.1.0`) and uses the workflow's run number as the
   build number, so every release has a higher Android `versionCode`. The
   tag is `v0.1.0-build.<n>`.
3. If nothing under `app/`, `packages/` or the workspace `pubspec.*` changed
   since the last release tag, there is no new release (a docs-only commit
   does not make a new app version). Run the workflow by hand with
   "force" to release anyway: Actions > release > Run workflow.
4. Android, Windows, macOS, Linux and web are built in parallel on GitHub's
   machines. If any build fails, nothing is published.
5. The release is created with the files, a table of links and GitHub's
   list of changes, and marked "latest".
6. The site and the web app are deployed to Pages (also when there was no
   new release, so a change to `site/` goes live).

To publish a new version name (`0.2.0`), change `version:` in
`app/pubspec.yaml`. The number after `+` there is ignored by releases.

## One-time setup (the owner)

1. **Repository visibility.** Release files and Pages are public only for a
   public repository. If the code must stay private, create a second,
   public repository for the downloads only, then in the private one set
   - variable `RELEASE_REPO` = `owner/that-repo` (Settings > Secrets and
     variables > Actions > Variables), and
   - secret `RELEASE_TOKEN` = a fine-grained token with "Contents: read and
     write" on that repository only.

   Pages for a private repository needs a paid GitHub plan.
2. **Pages.** Settings > Pages > Build and deployment > Source: **GitHub
   Actions**. With your own domain, also set variable `SITE_URL`, e.g.
   `https://ayna.app`.
3. **Android signing** (`docs/owner-tasks.md` §2 for making the key). Add
   four repository secrets:

   | Secret | Value |
   | --- | --- |
   | `ANDROID_KEYSTORE_BASE64` | the `.jks` file, base64 |
   | `ANDROID_KEYSTORE_PASSWORD` | the keystore password |
   | `ANDROID_KEY_ALIAS` | e.g. `upload` |
   | `ANDROID_KEY_PASSWORD` | the key password |

   The base64 text, copied to the clipboard on Windows:

   ```powershell
   [Convert]::ToBase64String([IO.File]::ReadAllBytes("$env:USERPROFILE\keys\ayna-upload.jks")) | Set-Clipboard
   ```

   Without these secrets every release still has the desktop and web files
   but no Android file, with a warning in the run. An APK signed with a
   throwaway key could never be updated by one signed with the real key.
   The workflow writes the key to the runner's temporary folder and deletes
   it after the build.

## Signing of the desktop builds (not done yet)

- **Windows:** `Ayna.exe` is not code-signed, so SmartScreen warns on first
  start ("More info" > "Run anyway"). A code-signing certificate costs money
  and is the owner's decision.
- **macOS:** `Ayna.app` is signed ad hoc and not notarized, so Gatekeeper
  blocks the first start: right-click > Open, or in Terminal
  `xattr -dr com.apple.quarantine /Applications/Ayna.app`. Signing and
  notarization need an Apple Developer account (paid).
- **Linux:** none needed.

These notes are also in every release's text.

## What has been checked, and what has not

Checked on the development machine (2026-12-14):
- Both workflow files parse; every `needs`, job output and step output
  they refer to exists.
- The release decision (`plan`): version read as `0.1.0`; a docs-only
  commit gives no release, an app change gives one (rehearsed in a scratch
  git repository).
- The Pages assembly: site plus web app served from a sub-path like
  `/<repo>/`; the web app's base path is rewritten and every file of the
  app loads from there, none from another site; the download buttons
  become links for the files given and stay "Coming soon" for the others
  (`app/test/stamp_site_test.dart`, and by eye in English and Persian).
- `flutter build web --build-number=7` writes build 7 into `version.json`.

**Not checked:** the workflow itself has never run, because the folder is
not a GitHub repository yet. The first run is the real test; read its log.
The Windows, macOS and Linux packaging steps were not run locally (no Mac
or Linux machine here), nor was the signed Android build in CI.
