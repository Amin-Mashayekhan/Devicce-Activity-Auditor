# 0001. One Flutter code base instead of a native Android app

Status: accepted, 2026-12.

## Context

The first plan and the first scaffold (removed on 2026-12-08)
were a native Kotlin app for Android only. The owner then asked for Android,
the web, Linux and macOS from one code base.

## Decision

The app is written in Flutter. The rules are a pure Dart package. What only
the operating system can do (projecting the screen, the usage log, the
Keystore, the desktop screenshot) is native code behind an interface, kept as
small as it can be.

## Consequences

- One set of screens, texts and tests for every platform.
- Android still needs Kotlin: a foreground service has to capture while the
  Flutter side is not running. Two rules therefore exist twice, in Dart and in
  Kotlin (the capture name and retention). They are held together by shared
  reference cases in `seed/golden/`, which both test suites read.
- The old scaffold is kept for reference and is not built.
