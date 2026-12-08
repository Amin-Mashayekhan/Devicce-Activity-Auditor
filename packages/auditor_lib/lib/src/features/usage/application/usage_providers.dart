import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meta/meta.dart';

/// The spans the usage screen offers.
enum UsageWindow {
  day(Duration(hours: 24)),
  twoDays(Duration(hours: 48));

  UsageWindow(this.length);

  final Duration length;
}

/// The usage screen's data: whether the log may be read, and if so the report.
@immutable
class UsageView {
  const UsageView({required this.access, this.report, this.labels = const {}});

  final UsageAccess access;

  /// Null unless [access] is granted.
  final UsageReport? report;

  /// App id to display name.
  final Map<String, String> labels;

  String labelFor(String appId) => labels[appId] ?? appId;
}

/// How far before the window the log is read. An app that was opened before
/// the window began and is still in front has its "came to front" event out
/// there; without it the session would be missing.
const Duration usageLookBehind = Duration(hours: 12);

/// The span the usage screen currently shows. It is what the user last
/// tapped on that screen, not a stored setting.
class UsageWindowChoice extends Notifier<UsageWindow> {
  @override
  UsageWindow build() => UsageWindow.day;

  // A named action, like every other change of state in the app.
  // ignore: use_setters_to_change_properties
  void choose(UsageWindow window) => state = window;
}

final usageWindowProvider = NotifierProvider<UsageWindowChoice, UsageWindow>(
  UsageWindowChoice.new,
);

final FutureProvider<UsageView> usageViewProvider =
    FutureProvider.autoDispose<UsageView>((ref) async {
      final window = ref.watch(usageWindowProvider);
      final source = ref.watch(usageSourceProvider);
      final access = await source.access();
      if (access != UsageAccess.granted) return UsageView(access: access);

      final now = ref.read(clockProvider).now().toUtc();
      final start = now.subtract(window.length);
      final log = await source.query(
        start: start.subtract(usageLookBehind),
        end: now,
      );
      return UsageView(
        access: access,
        labels: log.labels,
        report: buildUsageReport(
          events: log.events,
          windowStart: start,
          windowEnd: now,
          now: now,
        ),
      );
    });
