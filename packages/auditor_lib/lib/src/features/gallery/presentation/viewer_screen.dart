import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/gallery/presentation/capture_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One capture at full size, with the ones before and after it a swipe away.
///
/// The screen follows a capture, not a position in the list: while a session
/// runs, new captures arrive at the front of the list and the retention pass
/// removes old ones, and the picture on screen must not change under the
/// user's eyes because of either.
class ViewerScreen extends ConsumerStatefulWidget {
  const ViewerScreen({required this.initialId, super.key});

  final String initialId;

  @override
  ConsumerState<ViewerScreen> createState() => _ViewerScreenState();
}

class _ViewerScreenState extends ConsumerState<ViewerScreen> {
  late String _currentId = widget.initialId;
  late final PageController _pages;
  int _index = 0;

  List<CaptureRecord> get _records =>
      ref.read(capturesProvider).value ?? const [];

  @override
  void initState() {
    super.initState();
    final found = _records.indexWhere((r) => r.id == _currentId);
    _index = found < 0 ? 0 : found;
    _pages = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Puts the pager back on the capture being looked at after the list
  /// changed. When that capture is gone, its neighbour takes its place; when
  /// the list is empty, the screen closes.
  void _follow(List<CaptureRecord> records) {
    if (records.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }
    var index = records.indexWhere((r) => r.id == _currentId);
    if (index < 0) index = _index.clamp(0, records.length - 1);
    setState(() {
      _index = index;
      _currentId = records[index].id;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pages.hasClients) return;
      if (_pages.page?.round() != index) _pages.jumpToPage(index);
    });
  }

  void _step(int by) {
    final target = _index + by;
    if (target < 0 || target >= _records.length) return;
    _pages.animateToPage(
      target,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final id = _currentId;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.viewerDeleteConfirm),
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
    try {
      await ref.read(capturesProvider.notifier).delete([id]);
    } on Object catch (e) {
      ref.read(appLogProvider).warning('gallery', 'delete failed: $e');
      messenger.showSnackBar(SnackBar(content: Text(l10n.deleteFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final vault = ref.watch(captureVaultProvider);
    final records = ref.watch(capturesProvider).value ?? const [];
    ref.listen(capturesProvider, (_, next) {
      final value = next.value;
      if (value != null) _follow(value);
    });

    final record = _index < records.length ? records[_index] : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          record == null
              ? l10n.viewerTitle
              : '${fmt.day(CalendarDay.dayOf(record.takenAt.toLocal()), ref.watch(clockProvider).now())}'
                    ' · ${fmt.timeWithSeconds(record.takenAt)}',
        ),
        actions: [
          IconButton(
            tooltip: l10n.actionDelete,
            icon: const Icon(Icons.delete_outline),
            onPressed: record == null ? null : _delete,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                      _step(
                        Directionality.of(context) == TextDirection.ltr
                            ? -1
                            : 1,
                      ),
                  const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                      _step(
                        Directionality.of(context) == TextDirection.ltr
                            ? 1
                            : -1,
                      ),
                },
                child: Focus(
                  autofocus: true,
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: records.length,
                    onPageChanged: (index) {
                      if (index >= records.length) return;
                      setState(() {
                        _index = index;
                        _currentId = records[index].id;
                      });
                    },
                    itemBuilder: (context, index) {
                      final item = records[index];
                      return InteractiveViewer(
                        maxScale: 5,
                        child: Center(
                          child: Image(
                            key: ValueKey(item.id),
                            image: CaptureImage(vault, item.id),
                            fit: BoxFit.contain,
                            semanticLabel: l10n.captureSemantics(
                              fmt.timeWithSeconds(item.takenAt),
                            ),
                            errorBuilder: (context, error, _) =>
                                CaptureProblemBox(error),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Insets.s,
                vertical: Insets.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.viewerPrevious,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _index > 0 ? () => _step(-1) : null,
                  ),
                  Expanded(
                    child: Text(
                      record == null
                          ? ''
                          : l10n.viewerInfo(
                              fmt.integer(record.width),
                              fmt.integer(record.height),
                              fmt.bytes(record.byteSize),
                            ),
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.viewerNext,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _index < records.length - 1
                        ? () => _step(1)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
