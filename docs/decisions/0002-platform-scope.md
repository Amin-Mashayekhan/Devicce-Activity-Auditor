# 0002. Which platforms, and what each can do

Status: accepted, 2026-12.

## Decision

Targets: Android, the web, Linux, macOS. Windows has a runner as well,
because the development machine is Windows and it is the one desktop the code
can be run on there. iOS is not a target.

The request said "android, web, linux, OS"; "OS" is read as macOS.

## Why not iOS

iOS gives an app no way to take pictures of other apps' screens on a timer
and no usage log. What is left would be an app with a lock and nothing behind
it.

## What differs by platform

The differences are real and the app says so instead of hiding them
(`PlatformCapabilities`, `docs/platforms.md`):

- Only Android can capture while the app is closed, list app use, delete
  expired captures while closed, and unlock with a fingerprint.
- A browser captures what the user picks in the browser's own sharing
  dialog, while the tab is open.
- A desktop captures the main screen while the app's window is open.
