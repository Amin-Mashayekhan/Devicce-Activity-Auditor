import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/gallery/presentation/capture_image.dart';
import 'package:auditor_lib/src/features/gallery/presentation/viewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The stored captures as a grid, newest first, one group per day.
///
/// Only the tiles on screen exist, and only they read their pictures, so the
/// screen opens as fast with ten thousand captures as with ten.
class GalleryScreen extends ConsumerWidget {
  const GalleryScreen({super.key});

  Future<void> _deleteAll(
    BuildContext context,
    WidgetRef ref,
    int count,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.galleryDeleteAll),
        content: Text(l10n.galleryDeleteAllConfirm(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    String message;
    try {
      await ref.read(capturesProvider.notifier).deleteAll();
      message = l10n.deletedAll;
    } on Object catch (e) {
      ref.read(appLogProvider).warning('gallery', 'delete all failed: $e');
      message = l10n.deleteFailed;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final captures = ref.watch(capturesProvider);
    final count = captures.value?.length ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navCaptures),
        actions: [
          IconButton(
            tooltip: l10n.galleryRefresh,
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(capturesProvider.notifier).refresh(),
          ),
          IconButton(
            tooltip: l10n.galleryDeleteAll,
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: count == 0
                ? null
                : () => _deleteAll(context, ref, count),
          ),
        ],
      ),
      body: switch (captures) {
        AsyncValue(value: final records?) when records.isNotEmpty =>
          const _CaptureGrid(),
        AsyncValue(hasValue: true) => MessagePane(
          icon: Icons.photo_library_outlined,
          title: l10n.galleryEmptyTitle,
          body: l10n.galleryEmptyBody,
        ),
        AsyncValue(hasError: true) => MessagePane(
          icon: Icons.error_outline,
          title: l10n.galleryLoadError,
          action: FilledButton.tonal(
            onPressed: () => ref.read(capturesProvider.notifier).refresh(),
            child: Text(l10n.actionRetry),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

/// One day of the grid: where it starts in the list and how many it holds.
@immutable
class GalleryDay {
  const GalleryDay({
    required this.day,
    required this.start,
    required this.count,
  });

  /// Midnight of the day in the device's time zone.
  final DateTime day;
  final int start;
  final int count;
}

/// The list cut into days. One pass over the list, done when the list
/// changes and not when the grid scrolls.
final galleryDaysProvider = Provider<List<GalleryDay>>((ref) {
  final records = ref.watch(capturesProvider).value ?? const [];
  final days = <GalleryDay>[];
  var start = 0;
  DateTime? current;
  for (var i = 0; i < records.length; i++) {
    final day = CalendarDay.dayOf(records[i].takenAt.toLocal());
    if (current == null) {
      current = day;
    } else if (day != current) {
      days.add(GalleryDay(day: current, start: start, count: i - start));
      current = day;
      start = i;
    }
  }
  if (current != null) {
    days.add(
      GalleryDay(day: current, start: start, count: records.length - start),
    );
  }
  return days;
});

class _CaptureGrid extends ConsumerWidget {
  const _CaptureGrid();

  static const double _tileExtent = 150;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final records = ref.watch(capturesProvider).value ?? const [];
    final days = ref.watch(galleryDaysProvider);
    final now = ref.watch(clockProvider).now();
    if (records.isEmpty) return const SizedBox.shrink();

    // Tiles take the shape of the newest capture, within reason.
    final newest = records.first;
    final shape = newest.width / newest.height;
    final ratio = shape < 0.5 ? 0.5 : (shape > 1.8 ? 1.8 : shape);

    return CustomScrollView(
      slivers: [
        for (final day in days)
          SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    Insets.m,
                    Insets.m,
                    Insets.m,
                    Insets.s,
                  ),
                  child: Semantics(
                    header: true,
                    child: Text(
                      '${fmt.day(day.day, now)} · '
                      '${l10n.galleryCount(day.count)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: Insets.m),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _tileExtent,
                    mainAxisSpacing: Insets.s,
                    crossAxisSpacing: Insets.s,
                    childAspectRatio: ratio,
                  ),
                  itemCount: day.count,
                  itemBuilder: (context, index) {
                    final i = day.start + index;
                    // The list may have become shorter since the last build.
                    if (i >= records.length) return const SizedBox.shrink();
                    return _CaptureTile(
                      record: records[i],
                      extent: _tileExtent,
                    );
                  },
                ),
              ),
            ],
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: Insets.l)),
      ],
    );
  }
}

class _CaptureTile extends ConsumerWidget {
  const _CaptureTile({required this.record, required this.extent});

  final CaptureRecord record;
  final double extent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vault = ref.watch(captureVaultProvider);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final time = context.fmt.timeWithSeconds(record.takenAt);

    return Semantics(
      button: true,
      label: context.l10n.captureSemantics(time),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image(
                // Decoded at the size of the tile, not of the screen.
                image: ResizeImage(
                  CaptureImage(vault, record.id),
                  width: (extent * pixelRatio).round(),
                ),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (context, error, _) =>
                    CaptureProblemBox(error, showText: false),
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black54],
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 14, 6, 4),
                    child: Text(
                      time,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: Theme.of(context).textTheme.labelSmall
                          ?.copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ViewerScreen(initialId: record.id),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
