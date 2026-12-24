import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// First run: nothing on disk, so the app has to come up with the defaults
/// Ahmed approved, not with empty values.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('a first run is not loaded from disk, it is defaulted', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    expect(cubit.state.isLoaded, isTrue);
    expect(cubit.state.general.launchWithWindows, isFalse);
    // A startup launch lands in the floating widget; the switch turns that off.
    expect(cubit.state.general.startMinimized, isTrue);
    expect(cubit.state.general.singleInstance, isTrue);
    expect(cubit.state.general.checkForUpdates, isTrue);
    expect(cubit.state.general.language, AppLanguage.english);
    expect(cubit.state.general.themeMode, ThemeMode.dark);
  });

  test('monitoring starts at two seconds and counts both metrics', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    expect(cubit.state.monitoring.refreshSeconds, 2);
    expect(cubit.state.monitoring.widgetMetric, WidgetMetric.both);
    expect(cubit.state.monitoring.heavyCpuPercent, 25);
    expect(cubit.state.monitoring.heavyMemoryMb, 750);
  });

  test('safety starts with the confirmations on and no custom lists',
      () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    expect(cubit.state.safety.confirmBeforeKill, isTrue);
    expect(cubit.state.safety.confirmBeforeFreeze, isTrue);
    expect(cubit.state.safety.restorePointBeforeCleaning, isTrue);
    expect(cubit.state.safety.protectedProcesses, isEmpty);
    expect(cubit.state.safety.exceptions, isEmpty);
  });

  test('notifications, data and advanced have quiet defaults', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    expect(cubit.state.notifications.alertOnHeavyApp, isFalse);
    expect(cubit.state.notifications.dailySummary, isFalse);
    expect(cubit.state.notifications.quietHoursEnabled, isFalse);
    expect(cubit.state.data.logRetentionDays, 30);
    expect(cubit.state.advanced.diagnosticsEnabled, isFalse);
    expect(cubit.state.logPath, isNotEmpty);
  });

  test('a fresh install does not write anything until something changes',
      () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });
}
