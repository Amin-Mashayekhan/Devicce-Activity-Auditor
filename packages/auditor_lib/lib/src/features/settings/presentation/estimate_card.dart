import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the chosen settings will cost in storage, recomputed on every change.
///
/// The numbers come from the pure estimator; this widget only words them. It
/// says whether they rest on pictures really taken on this device or on an
/// assumption, because the two deserve different trust.
class EstimateCard extends ConsumerWidget {
  const EstimateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final settings = ref.watch(settingsControllerProvider);
    final calibration = ref.watch(calibrationProvider);
    final estimate = ref.watch(storageEstimateProvider);
    final perPicture = estimateBytesPerCapture(
      quality: settings.quality,
      scalePercent: settings.scalePercent,
      calibration: calibration,
    );
    final fitDays = estimate.daysThatFitUnderCap;

    Widget row(String label, int bytes) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: Insets.m),
          Text(fmt.bytes(bytes), style: theme.textTheme.titleSmall),
        ],
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.estimateTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: Insets.s),
            row(l10n.estimatePerPicture, perPicture),
            row(l10n.estimatePerDay, estimate.bytesPerDay),
            row(l10n.estimatePerWeek, estimate.bytesPerWeek),
            row(
              l10n.estimateSteady(settings.retentionDays),
              estimate.steadyStateBytes,
            ),
            if (estimate.exceedsCap && fitDays != null) ...[
              const SizedBox(height: Insets.s),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 18, color: scheme.tertiary),
                  const SizedBox(width: Insets.s),
                  Expanded(
                    child: Text(
                      l10n.estimateOverCap(
                        fmt.bytes(settings.storageCapBytes),
                        fmt.decimal(fitDays),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Insets.s),
            Text(
              calibration == null
                  ? l10n.estimateBasisAssumed
                  : l10n.estimateBasisMeasured(calibration.sampleCount),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
