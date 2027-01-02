import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/network_metric_mode.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// Everything the screen can change has to come back after a relaunch, which
/// here means a second cubit reading the same disk.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<SettingsCubit> relaunch() async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    return cubit;
  }

  test('the general section survives a relaunch', () async {
    final SettingsCubit first = await relaunch();
    await first.setStartMinimized(true);
    await first.setSingleInstance(false);
    await first.setCheckForUpdates(false);
    await first.setLanguage(AppLanguage.arabic);
    await first.setThemeMode(ThemeMode.light);

    final SettingsCubit second = await relaunch();
    expect(second.state.general.startMinimized, isTrue);
    expect(second.state.general.singleInstance, isFalse);
    expect(second.state.general.checkForUpdates, isFalse);
    expect(second.state.general.language, AppLanguage.arabic);
    expect(second.state.general.themeMode, ThemeMode.light);
  });

  test('the monitoring section survives a relaunch', () async {
    final SettingsCubit first = await relaunch();
    await first.setRefreshSeconds(7);
    await first.setWidgetMetric(WidgetMetric.memory);
    await first.setHeavyCpuPercent(40);
    await first.setHeavyMemoryMb(1500);

    final SettingsCubit second = await relaunch();
    expect(second.state.monitoring.refreshSeconds, 7);
    expect(second.state.monitoring.widgetMetric, WidgetMetric.memory);
    expect(second.state.monitoring.heavyCpuPercent, 40);
    expect(second.state.monitoring.heavyMemoryMb, 1500);
  });

  test('the network speed choice survives a relaunch', () async {
    final SettingsCubit first = await relaunch();
    await first.setNetworkMetricMode(NetworkMetricMode.downloadOnly);

    final SettingsCubit second = await relaunch();
    expect(
      second.state.monitoring.networkMetricMode,
      NetworkMetricMode.downloadOnly,
    );
  });

  test('the two speed switches survive a relaunch, apart from each other',
      () async {
    final SettingsCubit first = await relaunch();
    expect(first.state.monitoring.showCompactNetworkSpeed, isTrue);
    expect(first.state.monitoring.showExpandedNetworkSpeed, isTrue);
    await first.setShowCompactNetworkSpeed(false);
    await first.setShowExpandedNetworkSpeed(true);

    final SettingsCubit second = await relaunch();
    expect(second.state.monitoring.showCompactNetworkSpeed, isFalse);
    expect(second.state.monitoring.showExpandedNetworkSpeed, isTrue);

    await second.setShowCompactNetworkSpeed(true);
    await second.setShowExpandedNetworkSpeed(false);

    final SettingsCubit third = await relaunch();
    expect(third.state.monitoring.showCompactNetworkSpeed, isTrue);
    expect(third.state.monitoring.showExpandedNetworkSpeed, isFalse);
  });

  test('the maintenance settings survive a relaunch', () async {
    final SettingsCubit first = await relaunch();
    await first.setWeeklyTempCleanupEnabled(true);
    await first.setPurgeRamOnIdleEnabled(true);
    await first.setPurgeRamOnFocusModeStart(false);
    final DateTime ran = DateTime(2026, 12, 1, 9, 30);
    await first.recordTempCleanup(ran);

    final SettingsCubit second = await relaunch();
    expect(second.state.maintenance.weeklyTempCleanupEnabled, isTrue);
    expect(second.state.maintenance.purgeRamOnIdleEnabled, isTrue);
    expect(second.state.maintenance.purgeRamOnFocusModeStart, isFalse);
    expect(second.state.maintenance.lastTempCleanupAt, ran);
  });

  test('the safety section survives a relaunch, lists included', () async {
    final SettingsCubit first = await relaunch();
    await first.setConfirmBeforeKill(false);
    await first.setRestorePointBeforeCleaning(false);
    await first.addProtectedProcess('Brave');
    await first.addException('MsMpEng');

    final SettingsCubit second = await relaunch();
    expect(second.state.safety.confirmBeforeKill, isFalse);
    expect(second.state.safety.restorePointBeforeCleaning, isFalse);
    expect(second.state.safety.protectedProcesses, <String>['brave.exe']);
    expect(second.state.safety.exceptions, <String>['msmpeng.exe']);
  });

  test('notifications, data and advanced survive a relaunch', () async {
    final SettingsCubit first = await relaunch();
    await first.setAlertOnHeavyApp(true);
    await first.setDailySummary(true);
    await first.setQuietHours(enabled: true, startMinutes: 1290, endMinutes: 420);
    await first.setLogRetentionDays(90);
    await first.setDiagnosticsEnabled(true);

    final SettingsCubit second = await relaunch();
    expect(second.state.notifications.alertOnHeavyApp, isTrue);
    expect(second.state.notifications.dailySummary, isTrue);
    expect(second.state.notifications.quietHoursEnabled, isTrue);
    expect(second.state.notifications.quietHoursStartMinutes, 1290);
    expect(second.state.notifications.quietHoursEndMinutes, 420);
    expect(second.state.data.logRetentionDays, 90);
    expect(second.state.advanced.diagnosticsEnabled, isTrue);
  });

  test('the theme is written to the key the rest of the app already reads',
      () async {
    final SettingsCubit cubit = await relaunch();
    await cubit.setThemeMode(ThemeMode.light);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    // OverlayCubit reads this exact key at launch; a second key would make the
    // app open in the wrong theme.
    expect(prefs.getBool('syspulse_dark_mode'), isFalse);
  });

  test('a stored value of the wrong type falls back to the default', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'syspulse_settings_refresh_seconds_v1': 'fast',
      'syspulse_settings_language_v1': 'klingon',
    });

    final SettingsCubit cubit = await relaunch();
    expect(cubit.state.monitoring.refreshSeconds, 2);
    expect(cubit.state.general.language, AppLanguage.english);
  });
}
