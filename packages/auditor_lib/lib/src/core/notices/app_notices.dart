import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Things that went wrong in the background and that the user should know
/// about. Background work never opens a dialog and never throws into whatever
/// scheduled it; it files a notice, and the home screen shows it as a banner
/// the user can dismiss.
enum AppNotice {
  /// The settings file could not be read. It was kept under another name and
  /// the app started with default settings.
  settingsFileDamaged,

  /// A change of settings could not be written to disk.
  settingsNotSaved,

  /// The passcode file could not be read and was kept under another name.
  passcodeFileDamaged,
}

class AppNotices extends Notifier<Set<AppNotice>> {
  @override
  Set<AppNotice> build() => ref.watch(initialNoticesProvider);

  void report(AppNotice notice) {
    if (state.contains(notice)) return;
    state = {...state, notice};
  }

  void dismiss(AppNotice notice) {
    if (!state.contains(notice)) return;
    state = {...state}..remove(notice);
  }
}

/// Notices raised while the app was starting. Overridden by `bootstrap`.
final initialNoticesProvider = Provider<Set<AppNotice>>((ref) => const {});

final appNoticesProvider = NotifierProvider<AppNotices, Set<AppNotice>>(
  AppNotices.new,
);
