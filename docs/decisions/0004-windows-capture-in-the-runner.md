# 0004. Windows captures in the app's own native code, not through a script

Status: accepted, 2026-12. Replaces the first implementation.

## Context

Flutter has no screenshot API for the desktop. The first implementation kept
a PowerShell process running and asked it for pictures. It needed no C++ and
no toolchain beyond Flutter's.

When it was first run, Windows Defender stopped it: "This script contains
malicious content and has been blocked by your antivirus software." A script
host that reads the screen and returns it encoded is what malware does, and
the antivirus is right to stop it. Rewording the script until it passes would
be evading a protection, and would break again with the next definition
update.

## Decision

The Windows runner reads the screen itself (`windows/runner/screen_grabber.cpp`):
GDI copies and scales the primary screen, GDI+ encodes it as JPEG in memory,
and the bytes go to Dart over a method channel. The work runs on a worker
thread and is answered on the platform thread.

## Consequences

- The app does what it says in its own process, like any screenshot tool,
  instead of through a helper that looks like something else.
- Nothing unencrypted is written to disk, as before.
- Measured on the development machine: about 90 ms for a 1920x1080 screen at
  50 percent, off the thread that draws the app.
- Only the primary screen is captured. More screens are a later feature.
- The same lesson applies to Linux and macOS, which still call a screenshot
  tool per picture. Those tools are the systems' own and are not blocked, but
  a native implementation (PipeWire portal, ScreenCaptureKit) is the better
  long-term answer; see `docs/platforms.md`.
