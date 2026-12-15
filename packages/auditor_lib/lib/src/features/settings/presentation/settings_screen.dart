import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/app/app_info.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/core/ui/app_theme.dart';
import 'package:auditor_lib/src/core/ui/formatters.dart';
import 'package:auditor_lib/src/features/about/presentation/project_screen.dart';
import 'package:auditor_lib/src/features/capture/application/capture_controller.dart';
import 'package:auditor_lib/src/features/gallery/application/captures_provider.dart';
import 'package:auditor_lib/src/features/lock/application/lock_controller.dart';
import 'package:auditor_lib/src/features/lock/presentation/passcode_change_screens.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:auditor_lib/src/features/settings/presentation/estimate_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a fingerprint is enrolled on this device. Asked when the settings
/// screen opens, not at start-up.
final FutureProvider<bool> biometricAvailableProvider =
    FutureProvider.autoDispose<bool>(
      (ref) => ref.watch(biometricGateProvider).isAvailable(),
    );

/// Every choice the user has, in one scrolling list. Each control writes
/// through the settings controller, which clamps and saves; nothing here
/// touches storage.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.navSettings)),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: Insets.xl),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(l10n.settingsCapture),
                const _CaptureSection(),
                SectionTitle(l10n.settingsStorage),
                const _StorageSection(),
                SectionTitle(l10n.settingsSecurity),
                const _SecuritySection(),
                SectionTitle(l10n.settingsAppearance),
                const _AppearanceSection(),
                SectionTitle(l10n.settingsData),
                const _DataSection(),
                SectionTitle(l10n.settingsAbout),
                const _AboutSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _toast(ScaffoldMessengerState messenger, String text) => messenger
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));

/// A titled group of chips of which one is chosen. Chips wrap, so the group
/// fits any width and any text size.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.help,
    this.trailing,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T value) labelOf;
  final ValueChanged<T> onSelected;
  final String? help;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Insets.m,
        vertical: Insets.s,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.bodyLarge),
          if (help != null)
            Text(
              help!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: Insets.s),
          Wrap(
            spacing: Insets.s,
            runSpacing: Insets.xs,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(labelOf(value)),
                  selected: value == selected,
                  onSelected: (_) => onSelected(value),
                ),
              ?trailing,
            ],
          ),
        ],
      ),
    );
  }
}

/// A slider that shows its value while it is dragged and stores it when the
/// finger lifts, so a drag is one write and not a hundred.
class _CommitSlider extends StatefulWidget {
  const _CommitSlider({
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.display,
    required this.onCommit,
  });

  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double value) display;
  final ValueChanged<double> onCommit;

  @override
  State<_CommitSlider> createState() => _CommitSliderState();
}

class _CommitSliderState extends State<_CommitSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = (_dragging ?? widget.value).clamp(widget.min, widget.max);
    return Padding(
      padding: const EdgeInsets.only(top: Insets.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Insets.m),
            child: Row(
              children: [
                Expanded(
                  child: Text(widget.title, style: theme.textTheme.bodyLarge),
                ),
                const SizedBox(width: Insets.m),
                Text(widget.display(value), style: theme.textTheme.titleSmall),
              ],
            ),
          ),
          Slider(
            value: value,
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            label: widget.display(value),
            semanticFormatterCallback: widget.display,
            onChanged: (v) => setState(() => _dragging = v),
            onChangeEnd: (v) {
              setState(() => _dragging = null);
              widget.onCommit(v);
            },
          ),
        ],
      ),
    );
  }
}

class _CaptureSection extends ConsumerWidget {
  const _CaptureSection();

  Future<void> _askInterval(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final seconds = await showDialog<int>(
      context: context,
      builder: (_) => _IntervalDialog(initial: current),
    );
    if (seconds != null) {
      ref.read(settingsControllerProvider.notifier).setIntervalSeconds(seconds);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    const presets = CaptureLimits.intervalPresets;
    final custom = !presets.contains(settings.intervalSeconds);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Choice<int>(
          title: l10n.settingsInterval,
          values: [...presets, if (custom) settings.intervalSeconds],
          selected: settings.intervalSeconds,
          labelOf: (s) => fmt.duration(Duration(seconds: s)),
          onSelected: controller.setIntervalSeconds,
          trailing: ActionChip(
            avatar: const Icon(Icons.edit_outlined, size: 18),
            label: Text(l10n.settingsIntervalOther),
            onPressed: () =>
                _askInterval(context, ref, settings.intervalSeconds),
          ),
        ),
        _CommitSlider(
          title: l10n.settingsQuality,
          value: settings.quality.toDouble(),
          min: CaptureLimits.minQuality.toDouble(),
          max: CaptureLimits.maxQuality.toDouble(),
          divisions: (CaptureLimits.maxQuality - CaptureLimits.minQuality) ~/ 5,
          display: (v) => fmt.percent(v.round()),
          onCommit: (v) => controller.setQuality(v.round()),
        ),
        _CommitSlider(
          title: l10n.settingsScale,
          value: settings.scalePercent.toDouble(),
          min: CaptureLimits.minScalePercent.toDouble(),
          max: CaptureLimits.maxScalePercent.toDouble(),
          divisions:
              (CaptureLimits.maxScalePercent - CaptureLimits.minScalePercent) ~/
              5,
          display: (v) => fmt.percent(v.round()),
          onCommit: (v) => controller.setScalePercent(v.round()),
        ),
      ],
    );
  }
}

class _IntervalDialog extends StatefulWidget {
  const _IntervalDialog({required this.initial});

  final int initial;

  @override
  State<_IntervalDialog> createState() => _IntervalDialogState();
}

class _IntervalDialogState extends State<_IntervalDialog> {
  late final TextEditingController _text = TextEditingController(
    text: '${widget.initial}',
  );
  bool _invalid = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final seconds = int.tryParse(_text.text.trim());
    if (seconds == null ||
        seconds < CaptureLimits.minIntervalSeconds ||
        seconds > CaptureLimits.maxIntervalSeconds) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop(seconds);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final range = l10n.settingsIntervalDialogHint(
      fmt.integer(CaptureLimits.minIntervalSeconds),
      fmt.integer(CaptureLimits.maxIntervalSeconds),
    );
    return AlertDialog(
      title: Text(l10n.settingsIntervalDialogTitle),
      content: TextField(
        controller: _text,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        decoration: InputDecoration(
          helperText: _invalid ? null : range,
          errorText: _invalid ? range : null,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.actionSave)),
      ],
    );
  }
}

class _StorageSection extends ConsumerWidget {
  const _StorageSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    const retention = SettingsLimits.retentionPresets;
    const caps = SettingsLimits.capPresets;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Choice<int>(
          title: l10n.settingsRetention,
          values: [
            ...retention,
            if (!retention.contains(settings.retentionDays))
              settings.retentionDays,
          ],
          selected: settings.retentionDays,
          labelOf: l10n.daysValue,
          onSelected: controller.setRetentionDays,
        ),
        _Choice<int>(
          title: l10n.settingsCap,
          help: l10n.settingsCapHelp,
          values: [
            ...caps,
            if (!caps.contains(settings.storageCapBytes))
              settings.storageCapBytes,
          ],
          selected: settings.storageCapBytes,
          labelOf: fmt.bytes,
          onSelected: controller.setStorageCapBytes,
        ),
        _CommitSlider(
          title: l10n.settingsActiveHours,
          value: settings.activeHoursPerDay,
          min: SettingsLimits.minActiveHours,
          max: SettingsLimits.maxActiveHours,
          divisions:
              ((SettingsLimits.maxActiveHours - SettingsLimits.minActiveHours) *
                      2)
                  .round(),
          display: fmt.hours,
          onCommit: controller.setActiveHoursPerDay,
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: Insets.m),
          child: EstimateCard(),
        ),
      ],
    );
  }
}

class _SecuritySection extends ConsumerWidget {
  const _SecuritySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final fmt = context.fmt;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    final hasPattern = ref.watch(
      lockControllerProvider.select(
        (s) => s.kinds.contains(PasscodeKind.pattern),
      ),
    );
    final offersBiometric = ref.watch(
      platformCapabilitiesProvider.select((c) => c.biometric),
    );
    final offersPattern = ref.watch(
      platformCapabilitiesProvider.select((c) => c.patternUnlock),
    );
    const autoLock = SettingsLimits.autoLockPresets;

    Future<void> changePin() async {
      final messenger = ScaffoldMessenger.of(context);
      final changed = await Navigator.of(
        context,
      ).push<bool>(MaterialPageRoute(builder: (_) => const PinChangeScreen()));
      if (changed ?? false) _toast(messenger, l10n.pinChanged);
    }

    Future<void> togglePattern({required bool on}) async {
      final messenger = ScaffoldMessenger.of(context);
      if (on) {
        final saved = await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const PatternSetupScreen()),
        );
        if (saved ?? false) _toast(messenger, l10n.patternSaved);
        return;
      }
      try {
        await ref.read(lockControllerProvider.notifier).removePattern();
        _toast(messenger, l10n.patternRemoved);
      } on Object catch (e) {
        ref.read(appLogProvider).warning('lock', 'pattern not removed: $e');
        _toast(messenger, l10n.changeFailed);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.pin_outlined),
          title: Text(l10n.settingsChangePin),
          trailing: const Icon(Icons.chevron_right),
          onTap: changePin,
        ),
        if (offersPattern || hasPattern)
          SwitchListTile(
            secondary: const Icon(Icons.gesture),
            title: Text(l10n.settingsPattern),
            subtitle: Text(l10n.settingsPatternHelp),
            value: hasPattern,
            onChanged: (on) => togglePattern(on: on),
          ),
        if (offersBiometric)
          Consumer(
            builder: (context, ref, _) {
              final available =
                  ref.watch(biometricAvailableProvider).value ?? false;
              return SwitchListTile(
                secondary: const Icon(Icons.fingerprint),
                title: Text(l10n.settingsFingerprint),
                subtitle: Text(
                  available
                      ? l10n.settingsFingerprintHelp
                      : l10n.settingsFingerprintUnavailable,
                ),
                value: available && settings.biometricUnlock,
                onChanged: available ? controller.setBiometricUnlock : null,
              );
            },
          ),
        _Choice<int>(
          title: l10n.settingsAutoLock,
          values: [
            ...autoLock,
            if (!autoLock.contains(settings.autoLockSeconds))
              settings.autoLockSeconds,
          ],
          selected: settings.autoLockSeconds,
          labelOf: (s) => s == 0
              ? l10n.autoLockImmediately
              : fmt.duration(Duration(seconds: s)),
          onSelected: controller.setAutoLockSeconds,
        ),
      ],
    );
  }
}

class _AppearanceSection extends ConsumerWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Choice<AppLanguage>(
          title: l10n.settingsLanguage,
          values: AppLanguage.values,
          selected: settings.language,
          // A language is named in itself, so it can be found by someone
          // who cannot read the current one.
          labelOf: (language) => switch (language) {
            AppLanguage.system => l10n.languageSystem,
            AppLanguage.english => 'English',
            AppLanguage.arabic => 'العربية',
            AppLanguage.persian => 'فارسی',
          },
          onSelected: controller.setLanguage,
        ),
        _Choice<AppThemeMode>(
          title: l10n.settingsTheme,
          values: AppThemeMode.values,
          selected: settings.themeMode,
          labelOf: (mode) => switch (mode) {
            AppThemeMode.system => l10n.themeSystem,
            AppThemeMode.light => l10n.themeLight,
            AppThemeMode.dark => l10n.themeDark,
          },
          onSelected: controller.setThemeMode,
        ),
      ],
    );
  }
}

class _DataSection extends ConsumerWidget {
  const _DataSection();

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
  }) async {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final count = ref.watch(captureStatsProvider.select((s) => s.count));

    Future<void> deleteAll() async {
      final messenger = ScaffoldMessenger.of(context);
      final confirmed = await _confirm(
        context,
        title: l10n.settingsDeleteAll,
        body: l10n.galleryDeleteAllConfirm(count),
        action: l10n.actionDelete,
      );
      if (!confirmed) return;
      try {
        await ref.read(capturesProvider.notifier).deleteAll();
        _toast(messenger, l10n.deletedAll);
      } on Object catch (e) {
        ref.read(appLogProvider).warning('settings', 'delete all failed: $e');
        _toast(messenger, l10n.deleteFailed);
      }
    }

    Future<void> reset() async {
      final messenger = ScaffoldMessenger.of(context);
      final lock = ref.read(lockControllerProvider.notifier);
      final log = ref.read(appLogProvider);
      final confirmed = await _confirm(
        context,
        title: l10n.resetTitle,
        body: l10n.resetBody,
        action: l10n.resetConfirm,
      );
      if (!confirmed) return;
      try {
        await lock.resetEverything();
      } on Object catch (e) {
        log.warning('settings', 'reset failed: $e');
        _toast(messenger, l10n.resetFailed);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.delete_sweep_outlined),
          title: Text(l10n.settingsDeleteAll),
          subtitle: Text(l10n.galleryCount(count)),
          enabled: count > 0,
          onTap: deleteAll,
        ),
        ListTile(
          leading: const Icon(Icons.restart_alt),
          title: Text(l10n.settingsReset),
          subtitle: Text(l10n.settingsResetHelp),
          onTap: reset,
        ),
      ],
    );
  }
}

class _AboutSection extends ConsumerWidget {
  const _AboutSection();

  /// A short text someone can paste into a report. It holds no picture, no
  /// app name and no passcode: only what the app itself was doing.
  String _diagnostics(WidgetRef ref) {
    final settings = ref.read(settingsControllerProvider);
    final capabilities = ref.read(platformCapabilitiesProvider);
    final status = ref.read(captureControllerProvider);
    final stats = ref.read(captureStatsProvider);
    final stop = status.lastStop;
    final buffer = StringBuffer()
      ..writeln('Ayna $appVersion')
      ..writeln(
        'capture: ${capabilities.captureKind.name}, '
        'phase: ${status.phase.name}, '
        'last stop: ${stop?.reason.name ?? '-'} ${stop?.detail ?? ''}',
      )
      ..writeln(
        'settings: every ${settings.intervalSeconds}s, q${settings.quality}, '
        's${settings.scalePercent}, keep ${settings.retentionDays}d, '
        'cap ${settings.storageCapBytes}',
      )
      ..writeln('stored: ${stats.count} captures, ${stats.totalBytes} bytes')
      ..writeln('--- log')
      ..write(ref.read(appLogProvider).dump());
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(l10n.appTitle),
          subtitle: Text(l10n.aboutVersion(appVersion)),
        ),
        ListTile(
          leading: const Icon(Icons.volunteer_activism_outlined),
          title: Text(l10n.projectOpenTitle),
          subtitle: Text(l10n.projectOpenHelp),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProjectScreen()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Insets.m),
          child: Text(
            l10n.aboutPrivacy,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.copy_outlined),
          title: Text(l10n.aboutDiagnostics),
          subtitle: Text(l10n.aboutDiagnosticsHelp),
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: _diagnostics(ref)));
            _toast(messenger, l10n.diagnosticsCopied);
          },
        ),
      ],
    );
  }
}
