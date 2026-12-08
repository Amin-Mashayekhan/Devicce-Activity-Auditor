/// The version shown on the About screen and written into the diagnostics
/// text.
///
/// It is a constant so that the library needs no plugin to know it. A test
/// compares it with the version in the runner's `pubspec.yaml`, so the two
/// cannot drift apart.
const String appVersion = '0.1.0';
