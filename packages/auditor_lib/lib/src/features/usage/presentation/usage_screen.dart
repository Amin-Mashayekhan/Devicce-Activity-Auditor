import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/platform/system_services.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/usage/application/usage_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which apps were open, for how long, over the last day or two.
class UsageScreen extends ConsumerStatefulWidget {
  const UsageScreen({super.key});

  @override
  ConsumerState<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends ConsumerState<UsageScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The user grants access in the system's settings and comes back: the
    // screen asks again then, with no button to press.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(usageViewProvider),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final window = ref.watch(usageWindowProvider);
    final view = ref.watch(usageViewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navUsage),
        actions: [
          IconButton(
            tooltip: l10n.galleryRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(usageViewProvider),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Insets.m,
              vertical: Insets.s,
            ),
            child: SegmentedButton<UsageWindow>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: UsageWindow.day,
                  label: Text(l10n.usageWindowDay),
                ),
                ButtonSegment(
                  value: UsageWindow.twoDays,
                  label: Text(l10n.usageWindowTwoDays),
                ),
              ],
              selected: {window},
              onSelectionChanged: (selection) => ref
                  .read(usageWindowProvider.notifier)
                  .choose(selection.first),
            ),
          ),
          Expanded(
            child: switch (view) {
              AsyncValue(value: final data?) => _UsageBody(view: data),
              AsyncValue(hasError: true) => MessagePane(
                icon: Icons.error_outline,
                title: l10n.usageLoadError,
                action: FilledButton.tonal(
                  onPressed: () => ref.invalidate(usageViewProvider),
                  child: Text(l10n.actionRetry),
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          ),
        ],
      ),
    );
  }
}

class _UsageBody extends ConsumerWidget {
  const _UsageBody({required this.view});

  final UsageView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final report = view.report;

    if (view.access != UsageAccess.granted || report == null) {
      return MessagePane(
        icon: Icons.query_stats_outlined,
        title: l10n.usageAccessTitle,
        body: l10n.usageAccessBody,
        action: view.access == UsageAccess.denied
            ? FilledButton(
                onPressed: () =>
                    ref.read(usageSourceProvider).openAccessSettings(),
                child: Text(l10n.usageOpenSettings),
              )
            : null,
      );
    }
    if (report.isEmpty) {
      return MessagePane(
        icon: Icons.hourglass_empty,
        title: l10n.usageEmptyTitle,
        body: l10n.usageEmptyBody,
      );
    }

    var longest = 0;
    for (final total in report.totals) {
      if (total.total.inSeconds > longest) longest = total.total.inSeconds;
    }
    // Newest first: what was just used is what is looked for most.
    final sessions = report.sessions.reversed.toList(growable: false);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ReadableWidth(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Insets.m,
                Insets.s,
                Insets.m,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.usageTotal(fmt.duration(report.totalDuration)),
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(
                    l10n.usageNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: ReadableWidth(child: SectionTitle(l10n.usageTotalsTitle)),
        ),
        SliverList.builder(
          itemCount: report.totals.length,
          itemBuilder: (context, index) {
            final total = report.totals[index];
            return ReadableWidth(
              child: ListTile(
                title: Text(view.labelFor(total.appId)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.usageSessions(total.sessionCount)),
                    const SizedBox(height: Insets.xs),
                    LinearProgressIndicator(
                      value: longest == 0 ? 0 : total.total.inSeconds / longest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
                trailing: Text(fmt.duration(total.total)),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: ReadableWidth(child: SectionTitle(l10n.usageSessionsTitle)),
        ),
        SliverList.builder(
          itemCount: sessions.length,
          itemBuilder: (context, index) =>
              ReadableWidth(child: _SessionTile(sessions[index], view)),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: Insets.l)),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile(this.session, this.view);

  final UsageSession session;
  final UsageView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    return ListTile(
      dense: true,
      title: Text(view.labelFor(session.appId)),
      subtitle: Text(
        session.ongoing
            ? '${fmt.dateTime(session.start)} · ${l10n.usageOngoing}'
            : '${fmt.dateTime(session.start)} – ${fmt.time(session.end)}',
      ),
      trailing: Text(fmt.duration(session.duration)),
    );
  }
}
