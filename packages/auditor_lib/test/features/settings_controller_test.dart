import 'package:auditor_core/auditor_core.dart';
import 'package:auditor_lib/src/core/notices/app_notices.dart';
import 'package:auditor_lib/src/core/platform/document_store.dart';
import 'package:auditor_lib/src/core/platform/fakes/memory_document_store.dart';
import 'package:auditor_lib/src/core/platform/platform_providers.dart';
import 'package:auditor_lib/src/features/settings/application/settings_controller.dart';
import 'package:auditor_lib/src/features/settings/data/settings_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/unit_harness.dart';

void main() {
  late MemoryDocumentStore store;

  ProviderContainer container({
    AuditSettings initial = const AuditSettings(),
    Clock? clock,
  }) => makeContainer([
    documentStoreProvider.overrideWithValue(store),
    clockProvider.overrideWithValue(clock ?? Clock.fixed(t0)),
    initialSettingsProvider.overrideWithValue(initial),
  ]);

  setUp(() => store = MemoryDocumentStore());

  test('building the controller writes nothing', () async {
    for (final initial in [
      const AuditSettings(),
      const AuditSettings(quality: 80, language: AppLanguage.persian),
    ]) {
      final c = container(initial: initial);
      expect(c.read(settingsControllerProvider), initial);
      c.read(settingsControllerProvider.notifier);
      await pumpEventQueue();
    }
    expect(store.writeLog, isEmpty);
  });

  group('each setter pulls its value into the allowed range', () {
    // (name, setter, read back, too low, its clamp, too high, its clamp,
    // in range)
    final cases =
        <
          (
            String,
            void Function(SettingsController, num),
            num Function(AuditSettings),
            num,
            num,
            num,
            num,
            num,
          )
        >[
          (
            'interval',
            (s, v) => s.setIntervalSeconds(v.toInt()),
            (a) => a.intervalSeconds,
            0,
            CaptureLimits.minIntervalSeconds,
            999999,
            CaptureLimits.maxIntervalSeconds,
            60,
          ),
          (
            'quality',
            (s, v) => s.setQuality(v.toInt()),
            (a) => a.quality,
            -1,
            CaptureLimits.minQuality,
            1000,
            CaptureLimits.maxQuality,
            80,
          ),
          (
            'scale',
            (s, v) => s.setScalePercent(v.toInt()),
            (a) => a.scalePercent,
            1,
            CaptureLimits.minScalePercent,
            500,
            CaptureLimits.maxScalePercent,
            75,
          ),
          (
            'retention',
            (s, v) => s.setRetentionDays(v.toInt()),
            (a) => a.retentionDays,
            0,
            SettingsLimits.minRetentionDays,
            10000,
            SettingsLimits.maxRetentionDays,
            30,
          ),
          (
            'storage cap',
            (s, v) => s.setStorageCapBytes(v.toInt()),
            (a) => a.storageCapBytes,
            0,
            SettingsLimits.minCapBytes,
            1 << 50,
            SettingsLimits.maxCapBytes,
            ByteUnits.gib,
          ),
          (
            'active hours',
            (s, v) => s.setActiveHoursPerDay(v.toDouble()),
            (a) => a.activeHoursPerDay,
            0,
            SettingsLimits.minActiveHours,
            100,
            SettingsLimits.maxActiveHours,
            7.5,
          ),
          (
            'auto-lock',
            (s, v) => s.setAutoLockSeconds(v.toInt()),
            (a) => a.autoLockSeconds,
            -10,
            0,
            100000,
            SettingsLimits.maxAutoLockSeconds,
            300,
          ),
        ];

    for (final (name, set, get, low, lowClamp, high, highClamp, fine)
        in cases) {
      test(name, () async {
        final c = container();
        final controller = c.read(settingsControllerProvider.notifier);
        set(controller, low);
        expect(get(c.read(settingsControllerProvider)), lowClamp);
        set(controller, high);
        expect(get(c.read(settingsControllerProvider)), highClamp);
        set(controller, fine);
        expect(get(c.read(settingsControllerProvider)), fine);
        await pumpEventQueue();
        // What is on disk is the clamped value too.
        final stored = await SettingsRepository(store).load();
        expect(get(stored.settings), fine);
        expect(store.writeLog, hasLength(3));
      });
    }
  });

  test('setting a value equal to the current one writes nothing', () async {
    final c = container();
    final controller = c.read(settingsControllerProvider.notifier)
      ..setQuality(CaptureLimits.defaultQuality)
      ..setBiometricUnlock(false)
      ..setLanguage(AppLanguage.system)
      ..setThemeMode(AppThemeMode.system);
    await pumpEventQueue();
    expect(store.writeLog, isEmpty);

    controller
      ..setQuality(1000)
      // Clamps to the value it already has.
      ..setQuality(2000);
    await pumpEventQueue();
    expect(store.writeLog, [DocumentNames.settings]);
  });

  test('one change is exactly one write, and the file reloads to the same settings', () async {
    final c = container();
    c
        .read(settingsControllerProvider.notifier)
        .setLanguage(AppLanguage.persian);
    await pumpEventQueue();
    expect(store.writeLog, [DocumentNames.settings]);
    final reloaded = await SettingsRepository(store).load();
    expect(reloaded.settings, c.read(settingsControllerProvider));
    expect(reloaded.settings.language, AppLanguage.persian);
  });

  test('every setter of a non-numeric setting stores its value', () async {
    final c = container();
    c.read(settingsControllerProvider.notifier)
      ..setBiometricUnlock(true)
      ..setThemeMode(AppThemeMode.light)
      ..setLanguage(AppLanguage.english);
    await pumpEventQueue();
    expect(store.writeLog, hasLength(3));
    final reloaded = (await SettingsRepository(store).load()).settings;
    expect(reloaded.biometricUnlock, isTrue);
    expect(reloaded.themeMode, AppThemeMode.light);
    expect(reloaded.language, AppLanguage.english);
  });

  test('a failed write files a notice and does not throw', () async {
    final c = container();
    store.failNextWriteWith = StateError('disk full');
    c.read(settingsControllerProvider.notifier).setQuality(80);
    await pumpEventQueue();
    expect(c.read(appNoticesProvider), {AppNotice.settingsNotSaved});
    // The change stays in effect for this run.
    expect(c.read(settingsControllerProvider).quality, 80);
    expect(store.documents, isEmpty);

    // The next successful save takes the notice away.
    c.read(settingsControllerProvider.notifier).setQuality(70);
    await pumpEventQueue();
    expect(c.read(appNoticesProvider), isEmpty);
    expect((await SettingsRepository(store).load()).settings.quality, 70);
  });

  test(
    'acceptDisclosure stamps the time of the injected clock, in UTC',
    () async {
      final local = DateTime(2027, 3, 4, 10, 30, 5);
      final c = container(clock: Clock.fixed(local));
      c.read(settingsControllerProvider.notifier).acceptDisclosure();
      final accepted = c.read(settingsControllerProvider).disclosureAcceptedAt;
      expect(accepted, local.toUtc());
      expect(accepted!.isUtc, isTrue);
      await pumpEventQueue();
      expect(
        (await SettingsRepository(store).load()).settings.disclosureAcceptedAt,
        local.toUtc(),
      );
    },
  );
}
