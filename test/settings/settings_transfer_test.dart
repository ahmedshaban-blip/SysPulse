import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/settings_snapshot.dart';
import 'package:syspulse/features/settings/domain/entities/maintenance_interval.dart';
import 'package:syspulse/features/settings/domain/entities/network_metric_mode.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// Export and import: the document has to survive a round trip through text,
/// and an imported file is untrusted, so it is clamped like any other input.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<SettingsCubit> changed() async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    await cubit.setLanguage(AppLanguage.arabic);
    await cubit.setRefreshSeconds(9);
    await cubit.setWidgetMetric(WidgetMetric.cpu);
    await cubit.setHeavyCpuPercent(55);
    await cubit.setHeavyMemoryMb(1800);
    await cubit.setConfirmBeforeKill(false);
    await cubit.addProtectedProcess('Brave');
    await cubit.setDailySummary(true);
    await cubit.setLogRetentionDays(120);
    await cubit.setDiagnosticsEnabled(true);
    await cubit.setNetworkMetricMode(NetworkMetricMode.uploadOnly);
    await cubit.setShowCompactNetworkSpeed(false);
    await cubit.setShowExpandedNetworkSpeed(true);
    await cubit.setTempCleanupEnabled(true);
    await cubit.setTempCleanupInterval(
      const MaintenanceInterval(30, MaintenanceIntervalUnit.minutes),
    );
    await cubit.setPurgeRamOnIdleEnabled(true);
    await cubit.setPurgeRamOnFocusModeStart(false);
    await cubit.recordTempCleanup(DateTime(2026, 12, 1, 9, 30));
    return cubit;
  }

  test('a full round trip restores every value', () async {
    final SettingsCubit source = await changed();
    final String document = await source.exportSettings();
    expect(document, isNotEmpty);

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsCubit target = await openSettings();
    addTearDown(target.close);

    expect(await target.importSettings(document), isTrue);
    expect(snapshotOf(target), snapshotOf(source));
  });

  test('an imported document is written to disk, not only to memory', () async {
    final SettingsCubit source = await changed();
    final String document = await source.exportSettings();

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsCubit target = await openSettings();
    addTearDown(target.close);
    await target.importSettings(document);

    final SettingsCubit relaunched = await openSettings();
    addTearDown(relaunched.close);
    expect(relaunched.state.monitoring.refreshSeconds, 9);
    expect(relaunched.state.general.language, AppLanguage.arabic);
  });

  test('junk is refused and the current settings are left alone', () async {
    final SettingsCubit cubit = await changed();
    final SettingsSnapshot before = snapshotOf(cubit);

    for (final String junk in <String>['', 'not json', '[]', '{}', '{"general":7}']) {
      expect(await cubit.importSettings(junk), isFalse, reason: junk);
      expect(snapshotOf(cubit), before, reason: junk);
    }
  });

  test('numbers in the file are clamped, not trusted', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    const String document = '{"monitoring":{"refreshSeconds":9999,'
        '"heavyCpuPercent":-40,"heavyMemoryMb":1},'
        '"data":{"logRetentionDays":0}}';
    expect(await cubit.importSettings(document), isTrue);

    expect(cubit.state.monitoring.refreshSeconds, 60);
    expect(cubit.state.monitoring.heavyCpuPercent, 5);
    expect(cubit.state.monitoring.heavyMemoryMb, 64);
    expect(cubit.state.data.logRetentionDays, 1);
  });

  test('a partial document changes only what it names', () async {
    final SettingsCubit cubit = await changed();
    final SettingsSnapshot before = snapshotOf(cubit);

    const String document = '{"notifications":{"dailySummary":false}}';
    expect(await cubit.importSettings(document), isTrue);

    expect(cubit.state.notifications.dailySummary, isFalse);
    expect(cubit.state.general.language, before.general.language);
    expect(cubit.state.monitoring.refreshSeconds, before.monitoring.refreshSeconds);
    expect(cubit.state.safety.protectedProcesses, before.safety.protectedProcesses);
  });

  test('an unknown group or key is ignored instead of breaking the import',
      () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    const String document = '{"future":{"unknown":true},'
        '"monitoring":{"refreshSeconds":6,"teleport":true}}';
    expect(await cubit.importSettings(document), isTrue);
    expect(cubit.state.monitoring.refreshSeconds, 6);
  });
}
