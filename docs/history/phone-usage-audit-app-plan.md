# Plan — On-Device Usage & Screen Audit (Android)

**Status:** draft v1, for a builder who cannot ask the author questions.
**Scope of this plan:** a transparent, consent-based, on-device Android app that (a) summarises which apps were used in the last 24/48 h and (b) takes periodic screenshots at a configurable interval, keeps them for a configurable number of days at a configurable quality, and deletes them automatically — all protected behind an app lock (PIN / pattern / fingerprint).

This plan follows the method in `app-planning-agent-guide.md`: every decision carries its reason, the unhappy paths are designed, the platform break-points get their own section, and every milestone ends in a check that is true or false. Where a fact about the platform is used, its source is cited inline so the builder can re-verify instead of trusting this document.

---

## 0. The ethical / legal boundary (read first — it is a design constraint, not a preamble)

This app is **visible monitoring with consent**, not covert surveillance. The boundary below is not optional polish; three of the originally requested features are **designed out on purpose** because they are simultaneously (a) blocked by modern Android, (b) banned by Google Play, and (c) the defining signature of stalkerware. Building them would produce an app that cannot ship, breaks on current devices, and harms a non-consenting person.

**Designed out — do not implement under any framing:**

| Requested feature | Why it is out |
|---|---|
| Hidden / disguised / removable launcher icon | Android 10+ prevents an app from suppressing its launcher icon; the system shows a synthesised icon pointing at app settings. Icon suppression is catalogued as a malware technique ([MITRE ATT&CK T1628.001](https://attack.mitre.org/techniques/T1628/001)). |
| "Imperceptible" screen capture with no indicator | The only non-root path is `MediaProjection`, which forces a persistent screen-capture indicator and (Android 14+) a typed foreground service + re-consent ([Android docs](https://developer.android.com/media/grow/media-projection)). There is no supported way to hide it. |
| Covert operation generally | Google Play allows monitoring apps **only** with prominent disclosure, user consent, the `IsMonitoringTool` manifest flag, a Play-listing disclosure, and a **persistent notification + unique icon shown to the monitored person**; "secret surveillance solutions" are removed ([Play policy](https://support.google.com/googleplay/android-developer/answer/9888380)). |

**Kept, because they are legitimate in a transparent tool:**

- App-usage timeline (24/48 h and configurable).
- Periodic screenshots **with the system indicator visible** and an app-owned persistent "capturing" notification.
- Configurable interval, image quality, resolution, retention days; automatic deletion.
- App lock (PIN / pattern / biometric) — here it protects *captured data on the holder's own device from third parties*, which is a normal security feature, not a way to lock a victim out.
- A live storage estimate so the user chooses settings with eyes open.

**Legitimate target users:** a person auditing their **own** device; a parent monitoring a minor's device **with the child aware of it**; an employer on a **company-owned, enrolled** device where the employee has been told. The app must make the "someone is monitoring this device" fact unavoidable on the monitored device.

**Non-goals (write these down so the builder does not fill the gap with guesses):** no covert mode, no icon hiding, no indicator suppression; no keylogging, no reading other apps' message/notification content beyond what a screenshot shows; **no network upload / cloud sync of captures at all** (on-device only — see §2); no iOS (see §4 capability table); no root. If a future request asks for any of these, it changes the product category to stalkerware and must be refused at the planning level, not coded.

---

## 1. The core promise

> **Every capture the app takes behaves exactly as the user configured, never leaves the device, is readable only by the lock-holder, and is deleted on time — and the monitored person can always see that capturing is on.**

That is the one thing to get right. It splits into four testable claims, and the test effort (§6) concentrates here:

1. **Bounded & correct retention/deletion.** A screenshot older than the retention window is gone; one inside it is kept. Deletion runs even if the app was never reopened.
2. **On-device & confidential.** No capture byte crosses the network; captures are encrypted at rest; only the lock-holder can view them.
3. **Faithful configuration.** Interval, quality, resolution, retention and the storage estimate match what the user picked, within a stated tolerance.
4. **Always visible.** Whenever capture is active, the OS indicator **and** the app's own persistent notification are present; stopping capture stops both.

Anything else (nice summaries, charts) is secondary; a defect there is cosmetic, a defect in the four claims above is a breach of the promise.

---

## 2. Decisions that are expensive to change (made now, with reasons)

- **D1 — Platform: Android only, `minSdk 26` (8.0), `targetSdk` = latest stable at build time.**
  Reason: iOS cannot read a free app-usage log or screen-capture other apps (confirmed in §4). `UsageStatsManager` and `BiometricPrompt` are comfortable from API 23–26; targeting 26+ avoids a long tail of legacy foreground-service behaviour. *Open:* confirm the exact `minSdk` against the device floor the owner actually needs; raising it later is cheap, lowering it is not.

- **D2 — Native Kotlin + Jetpack Compose, not Flutter.**
  Reason: essentially the entire app is platform-bound — `MediaProjection`, `UsageStatsManager`, a typed foreground service, `WorkManager`, `BiometricPrompt`, `EncryptedFile`/Keystore. In Flutter all of this lives in platform channels, i.e. you write the hard part in Kotlin anyway and pay an FFI seam on top. Native removes a whole layer with no feature lost. (Noted because the author's other project is Flutter — this is a deliberate departure, not an oversight.) *Rejected:* Flutter (platform-channel tax for zero shared-UI benefit, since there is no second platform); React Native (same reason, worse screen-capture story).

- **D3 — Storage is on-device only; no server, no account, no cloud.**
  Reason: captures are the most sensitive data imaginable (full-screen images). Not uploading them removes a whole class of breach, legal exposure, and Play "User Data" obligations, and it is also what the user asked for (local retention + auto-delete). This is a core-promise decision (§1.2), not a feature we might add later. If sync is ever wanted it is a new product with its own privacy review — not an increment.

- **D4 — Capture storage format & layout, versioned from day one.**
  Images: **WebP** (lossy, quality tunable) — ~25–35 % smaller than JPEG at equal quality, native on Android. Each capture = one encrypted image file + one metadata row (id, UTC timestamp, source-app package if known, width/height, byte size, quality, schema version). Metadata lives in a **Room** DB carrying a `schema_version` from v1 with a written migration path. Reason: the second release must read what the first wrote (guide §2); a stored `schema_version` and documented upgrade are the only way.

- **D5 — Encryption at rest.** Image files via Jetpack Security `EncryptedFile`, key in Android Keystore; DB via SQLCipher *or* store only non-sensitive metadata in Room and keep all pixels in encrypted files. Reason: an app lock on the UI is worthless if another app or a USB pull can read the raw files. *Open:* decide SQLCipher-on-Room vs. encrypted-files-only; default to **encrypted files + plain metadata DB** for simplicity unless metadata itself is deemed sensitive.

- **D6 — Capture engine is a typed foreground service (`mediaProjection`).** Reason: Android 14+ requires the `FOREGROUND_SERVICE_MEDIA_PROJECTION` permission and a `mediaProjection` service type, and the projection must be re-authorised per session ([docs](https://developer.android.com/media/grow/media-projection)). The persistent notification is mandatory and is reused as our "capturing is on" indicator (§1.4) — a constraint turned into the right behaviour.

- **D7 — Settings vs. remembered state are separate stores (guide §4).** User choices (interval, quality, retention, lock type) in encrypted `DataStore`; disposable runtime state (last-capture time, service-restart bookkeeping) elsewhere, safe to wipe.

- **D8 — Pinned toolchain.** Record exact versions of Android Gradle Plugin, Kotlin, Compose BOM, `WorkManager`, `BiometricPrompt`, `androidx.security` in the plan and CI. Reason: guide §5 — a dependency bump can demand a newer build toolchain.

- **D9 — Compliance surface is a first-class feature, not an afterthought:** `IsMonitoringTool` manifest flag, the monitored-person disclosure screen, the Play-listing copy, and the data-safety form are **tasks with owners and checks**, because without them the app is unlistable regardless of code quality.

---

## 3. The unhappy paths (per feature)

Each needs a plain-language, on-screen answer. Ordered roughly by likelihood.

**Permissions / enablement**
- **Usage Access not granted** (it is granted in Settings, not a runtime dialog — `ACTION_USAGE_ACCESS_SETTINGS`; [UsageStatsManager](https://developer.android.com/reference/android/app/usage/UsageStatsManager)). → Empty state that explains *why* and a button that opens the exact settings page; the timeline screen works degraded (screenshots still list, "app name unknown").
- **Projection consent denied or revoked mid-session.** The OS can end projection on screen lock, on a new projection session, or on user stop. → Detect session end, stop the service cleanly, show a "capture paused — tap to resume" state; never silently retry in a way that re-prompts repeatedly.
- **Biometric enrolment removed / no biometric hardware.** → Fall back to PIN/pattern; never leave the vault unlockable. Lock type is multi-select (checkboxes, as requested) but **at least one non-biometric factor is mandatory** so a sensor failure never locks the owner out.
- **Exact-alarm / battery-optimisation killing the scheduler.** → Deletion uses `WorkManager` (survives reboot, batches) not an in-app timer; if periodic capture needs reliability, surface the battery-optimisation exemption request *with a reason shown*, and state honestly in UI that the OS may still delay things.

**Capture & storage**
- **Storage full / write fails.** → Stop capturing, keep existing data, show a clear "storage full, capture paused" banner; never corrupt the DB. Write images atomically (temp file → `fsync` → rename) per guide §4.
- **Corrupt metadata DB or settings file.** → Rename-and-keep the damaged file, start from defaults, tell the user their old file was preserved (guide §4 "Seen in practice").
- **Device asleep / screen off.** → Do **not** capture a black screen on a loop. Capture only while the screen is interactive; this is also the basis of the storage estimate (§4 memory). Decide and document the rule for the usage timeline when the device was off (gaps are shown as gaps, not invented).
- **Clock / timezone change while running.** → All timestamps stored in **UTC**, displayed in local time; retention math is on UTC instants, so a DST or timezone shift never deletes the wrong day (guide §4 Time).
- **Double start / double stop of capture** (double-tap). → Service start/stop is idempotent; one capture loop at most.

**Lifecycle & upgrade**
- **App killed by system, battery dies, reboot.** → On boot, the app does **not** auto-resume covert capture; it restores the *deletion* schedule and shows capture as stopped until the user re-consents (matches the OS projection model and the transparency promise).
- **Update over an older version with saved data.** → Room migration tested with a real v1 DB (§6). A capture from v1 must still open in v2.
- **Huge data / very long app names / RTL & non-Latin app labels.** → Lists virtualised; labels truncated with full value on tap; layout tested in Persian/Arabic RTL and at smallest size (guide §4 Languages).

**Transparency-specific (unique to this app)**
- **Monitored person opens the app.** → They can always see: capturing on/off, what is stored, retention, and how to stop it. There is no state in which monitoring is active but hidden.

---

## 4. Where this app will break — platform sections

### Capability table (the one platform comparison that matters here)

| Feature | Android (in scope) | iOS (non-goal) |
|---|---|---|
| List of apps used + times | ✅ `UsageStatsManager`, `PACKAGE_USAGE_STATS` granted in Settings; `queryEvents` for foreground/background transitions, `queryUsageStats` for aggregates ([docs](https://developer.android.com/reference/android/app/usage/UsageStatsManager)) | ❌ Screen Time (`DeviceActivity`/`FamilyControls`) is aggregate & parental-only; no free usage log |
| Screenshot of the whole screen / other apps | ⚠️ Only via `MediaProjection`, with a visible indicator + typed FGS ([docs](https://developer.android.com/media/grow/media-projection)) | ❌ Hard sandbox; not possible |
| Auto-delete after N days | ✅ `WorkManager` periodic work | — |
| App lock: pattern / fingerprint / PIN | ✅ `BiometricPrompt` + custom PIN/pattern UI | (n/a — platform out of scope) |
| Hidden icon / covert mode | ❌ Blocked since Android 10 + against policy (§0) | ❌ |

iOS is a **non-goal with a reason**: the two defining features cannot be built there at all. Do not let shared-looking requirements tempt a cross-platform abstraction for a second platform that can never run the app.

### Time
- Store every instant in **UTC**; convert only for display. No `System.currentTimeMillis()` scattered in logic — one `Clock` interface, injected, replaceable in tests. Enforce mechanically: **CI greps for forbidden direct clock calls outside the clock layer** (guide §4 "Seen in practice"). This makes retention/deletion deterministically testable.
- Written rule for a deletion pass missed because the device was off: it runs at the next opportunity and deletes everything now past the window (not "one day per run").

### Saved data
- Atomic image writes (temp → rename). **One writer per file; writes serialised** through a single dispatcher/queue — the guide's "Seen in practice" race (delayed save vs. save-on-exit colliding on Windows) maps directly to the capture-write vs. deletion-sweep collision here. A deletion sweep must never run concurrently with a write to the same id.
- Retention/deletion is pure logic over `(now, retentionDays, list<capture-meta>)` → `list<ids-to-delete>`, with no IO, so it is exhaustively testable (§6).

### Network
- There is none for captures (D3). The only network is optional reverse-geocoding/app-label lookups — and even those are avoided; app labels come from `PackageManager` locally. **No secret keys in the app** (guide §4). If any network is added later, it needs a timeout, a visible failure state, and a disclosure of what is sent.

### Permissions (ask at the moment of use, with a reason — guide §4)
- Usage Access: asked from the timeline screen, not at launch.
- Projection consent: asked when the user taps "Start capturing", never at onboarding.
- Biometric: configured when the user chooses the lock type.
- Notifications (Android 13+ `POST_NOTIFICATIONS`): requested **after** onboarding explains that a persistent capture notification is required — the guide's exact "Seen in practice" lesson about the Android notification prompt landing over onboarding.
- Every refused permission has a visible path back to the right settings page.

### Work while the app is closed
- No in-app timer for scheduling. Hand `WorkManager` the deletion schedule in advance; it survives reboot.
- Capture itself is **not** a background-forever feature by design and by OS constraint: projection is session-scoped and user-visible. Do not promise "always-on invisible capture"; the OS will not deliver it and the policy forbids it.
- Verify every claim the UI makes against what the OS actually does (guide §4 "Seen in practice": a banner once promised "a few minutes late" while the OS showed a one-hour window).

### Who owns what (guide §4 — lifecycle of resources)
- For the `MediaProjection`, the `VirtualDisplay`, the `ImageReader`, the capture coroutine, the foreground service, the `WorkManager` work, and the DB connection: the plan names who creates and who closes each. The classic "two layers share one loader, the first closes it" bug (guide: the blank map) maps here to the `VirtualDisplay`/`ImageReader` being torn down while a capture frame is still in flight. One owner, explicit close.

### Privacy & safety
- Collect the least that does the job; every stored field justified. State in-app and in the data-safety form that captures never leave the device.
- Licence-check every dependency, and any bundled font/icon, before inclusion.

---

## 5. Structure that prevents bugs

- **Pure core (no Android, no clock, no IO):**
  - `RetentionPolicy`: `(now, retentionDays, captures) → idsToDelete`.
  - `StorageEstimator`: `(intervalSec, avgImageBytes, activeHoursPerDay, retentionDays) → bytesPerDay, bytesPerWeek, bytesAtSteadyState`.
  - `UsageSummariser`: `(list<UsageEvent>, window) → perAppTotals, sessions`.
  - `CaptureScheduler` decision logic: given screen-on state and last-capture time, "capture now?".
  These are the core promise; they are cheap to test to completion.

- **Platform services behind interfaces, each with a fake for tests:** `Clock`, `ProjectionController`, `ImageStore` (encrypted write/read/delete), `UsageProvider`, `BiometricGate`, `Notifier`, `Scheduler` (WorkManager wrapper).

- **One source of truth per fact.** The app version shown on the About screen is read from `BuildConfig`, and a test asserts it equals the Gradle `versionName` (guide §5 "Seen in practice"). The storage estimate shown in Settings and the real bytes written share the same `StorageEstimator` constants — a test pins them together.

- **Pinned toolchain** (D8), written into both the plan and CI.

---

## 6. Test plan

- **Reference data for the core promise — written before the code:**
  - *Retention:* a fixed table of `(now, retentionDays, captures-with-UTC-timestamps)` → exact `idsToDelete`, including DST-boundary and timezone-change cases. The calculation is "done" when all pass.
  - *Storage estimate:* known `(interval, size, hours, days)` → expected bytes within a stated tolerance; the numbers in §7 below are part of this fixture.
  - *Usage summary:* a fixed list of `UsageEvent`s → expected per-app totals and session list, including an app left in the foreground across the window edge.
- **Tests never wait on real time:** inject the `Clock`, use fake timers; never mix fake time with real file/network IO in one test (guide §6 — it hangs).
- **A new regression test is seen failing against the old code once** before the fix is accepted.
- **After any fix, run everything** — the guide's flaky-test-causes-two-hangs lesson applies to the capture-write vs. deletion-sweep race especially.
- **A flaky test is a finding,** usually a real race (likely the write/delete serialisation).
- **CI from milestone 1, on real Android targets (emulator matrix + at least one physical device run per release):** build + unit + instrumented tests on every change, from when the app is empty. Fresh checkout each run.
- **Device walk-through checklist per release (automation can't see these):** fresh install; onboarding; grant then refuse each permission; start capture and confirm the OS indicator + notification are both present; lock with each factor and with a failed biometric; fill storage; change timezone; reboot and confirm deletion schedule restored and capture shown as stopped; update over a v1 install with real data.
- **Check outside the app:** inspect the actual encrypted files on disk (count, timestamps, that deleted ones are truly gone), the `WorkManager` scheduled-work dump, and a network log proving **zero** capture egress — stronger proof than the app's own screen (guide §6).
- **State what was not tested** in the progress file ("built in CI, run on Pixel 6 / API 34; not run on any API 26 physical device").

---

## 7. Storage estimate (verified math, and it ships in the app)

Formula the `StorageEstimator` uses and the Settings screen shows live:

```
imagesPerDay   = activeScreenHours * 3600 / intervalSeconds
bytesPerDay    = imagesPerDay * avgImageBytes
steadyState    = bytesPerDay * retentionDays      // disk used once the window is full
```

Default assumptions (stated in the UI so the user can adjust): **~4 h of screen-on per day**, **WebP ≈ 250 KB per full-screen capture**. These reproduce the figures from the original analysis:

| Interval | Per hour (screen on) | Per day (~4 h) | Steady state, 7-day retention |
|---|---|---|---|
| every 5 s | ~180 MB | ~700 MB | ~4.8 GB |
| every 10 s | ~90 MB | ~350 MB | ~2.5 GB |
| every 30 s | ~30 MB | ~120 MB | ~820 MB |
| every 60 s | ~15 MB | ~60 MB | ~410 MB |
| every 5 min | ~3 MB | ~12 MB | ~84 MB |

Lowering WebP quality and halving resolution cuts these a further **~50–70 %**. **Default interval = 30–60 s** — aggressive intervals fill storage fast, and the live estimate must turn visibly red past a user-set cap. The estimate is a tested artifact (§6), not a decorative label.

---

## 8. Order of work (milestones, each ending in a true/false check)

- **M0 — Thin slice through everything.** Empty app that: shows one screen, writes one encrypted dummy file, schedules a `WorkManager` job that deletes it after a fake retention, behind a PIN lock, with CI building + testing an installable APK. *Check:* CI green on a fresh checkout; APK installs; the dummy file is provably deleted on schedule; PIN gates the screen. Flushes out signing, FGS, Keystore, and packaging in week one.
- **M1 — Riskiest part next: `MediaProjection` capture.** Prove a single consented screenshot can be taken, encrypted, and read back, with the indicator + notification visible, on Android 14+ (the typed-FGS + re-consent path is the highest-risk unknown). *Check:* instrumented test + device walk-through confirm one capture round-trips; outside-the-app file inspection confirms it is encrypted.
- **M2 — Usage timeline.** `UsageStatsManager` 24/48 h summary with the unhappy paths (permission off, device-off gaps). *Check:* reference-data `UsageSummariser` tests pass; refused-permission empty state works on device.
- **M3 — Periodic capture + retention + live estimate.** Interval/quality/resolution/retention settings; `StorageEstimator` wired to UI and to real writes; deletion sweep. *Check:* storage-estimate fixtures pass; a timed run leaves exactly the expected file count; write/delete serialisation test passes.
- **M4 — Lock: PIN + pattern + biometric (multi-select, ≥1 non-biometric mandatory).** *Check:* each factor unlocks; removed biometric falls back; vault never unopenable.
- **M5 — Compliance & release.** `IsMonitoringTool` flag, monitored-person disclosure screen, Play-listing copy, data-safety form, changelog, signing key (owner-created), version-tag-matches-app check. One **practice release** before the real one. *Check:* a tag/version mismatch fails CI; update-over-v1 with real data verified.

**Release & update path early:** signing key created and safely kept **by the owner, not an agent** (guide §2 — a different key breaks updates and loses user data); test installing the new build over the old one with real saved captures; write the rollback step.

---

## 9. For the builder (who has only this plan)

- Every decision above carries its reason — apply the reason to cases not foreseen here.
- **Actions reserved for the owner, never an agent:** creating/keeping the signing key; publishing to Play; submitting the data-safety form; deleting user data irreversibly; any decision to add covert behaviour (which is out of category — refuse at planning).
- Keep a **progress file** the builder updates, so work resumes without loss.
- Report honestly: what was built, what was verified and how, what was not, what failed. "All done" without evidence is treated as unverified.
- Plan a **review by someone who did not write the code** against this plan (guide §8 — a review of finished, test-passing work still found eight fixes).

## 10. Pre-handover checklist (guide §9)

1. Core promise named and its four claims each have a test? ✅ §1, §6.
2. Every expensive-to-change decision made or marked open? ✅ §2 (open: exact `minSdk`, SQLCipher-vs-encrypted-files).
3. Every feature has its unhappy paths? ✅ §3.
4. Capability table present (multi-platform question settled)? ✅ §4 — and iOS ruled out with reason.
5. Every milestone ends in a true/false check? ✅ §8.
6. Test plan has reference data, CI on real targets, device walk-through? ✅ §6.
7. Release path and update path planned? ✅ §8.
8. Assumptions, open questions, non-goals listed? ✅ §0, §2, §4, §7.
9. Could a builder who cannot ask anything start tomorrow? Intended yes — the two open items in §2 are the only blockers and both have a stated default.

---

### Open questions for the owner (the only things an agent should not just decide)
1. Real `minSdk` floor — which oldest device must run this?
2. Metadata sensitivity — encrypted-files-only (default) or full SQLCipher DB?
3. Intended user exactly: self-audit, parental (child aware), or company-owned device? It changes the disclosure-screen copy and the Play listing, not the code.
