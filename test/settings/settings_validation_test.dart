import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// A number typed into a box is a wish until it is clamped. These tests go in
/// through the cubit and come back out of a fresh one, so the clamped value is
/// the value that was actually stored.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<int> storedRefresh(SettingsCubit cubit) async {
    final SettingsCubit after = await openSettings();
    addTearDown(after.close);
    return after.state.monitoring.refreshSeconds;
  }

  test('the refresh interval is held between 1 and 60 seconds', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setRefreshSeconds(0);
    expect(cubit.state.monitoring.refreshSeconds, 1);

    await cubit.setRefreshSeconds(-30);
    expect(cubit.state.monitoring.refreshSeconds, 1);

    await cubit.setRefreshSeconds(3600);
    expect(cubit.state.monitoring.refreshSeconds, 60);

    await cubit.setRefreshSeconds(15);
    expect(await storedRefresh(cubit), 15);
  });

  test('the heavy CPU threshold is held between 5 and 100 percent', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setHeavyCpuPercent(0);
    expect(cubit.state.monitoring.heavyCpuPercent, 5);

    await cubit.setHeavyCpuPercent(400);
    expect(cubit.state.monitoring.heavyCpuPercent, 100);

    await cubit.setHeavyCpuPercent(35);
    expect(cubit.state.monitoring.heavyCpuPercent, 35);
  });

  test('the heavy memory threshold is held between 64 and 65536 MB', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setHeavyMemoryMb(0);
    expect(cubit.state.monitoring.heavyMemoryMb, 64);

    await cubit.setHeavyMemoryMb(999999);
    expect(cubit.state.monitoring.heavyMemoryMb, 65536);

    await cubit.setHeavyMemoryMb(2048);
    expect(cubit.state.monitoring.heavyMemoryMb, 2048);
  });

  test('log retention is held between 1 and 3650 days', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setLogRetentionDays(0);
    expect(cubit.state.data.logRetentionDays, 1);

    await cubit.setLogRetentionDays(100000);
    expect(cubit.state.data.logRetentionDays, 3650);

    await cubit.setLogRetentionDays(90);
    expect(cubit.state.data.logRetentionDays, 90);
  });

  test('quiet hours are held inside one day', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setQuietHours(enabled: true, startMinutes: -10, endMinutes: 5000);
    expect(cubit.state.notifications.quietHoursStartMinutes, 0);
    expect(cubit.state.notifications.quietHoursEndMinutes, 1439);
    expect(cubit.state.notifications.quietHoursEnabled, isTrue);
  });

  test('a clamped value is what gets written, not the raw number', () async {
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);

    await cubit.setRefreshSeconds(9999);
    await cubit.setHeavyMemoryMb(1);

    final SettingsCubit after = await openSettings();
    addTearDown(after.close);
    expect(after.state.monitoring.refreshSeconds, 60);
    expect(after.state.monitoring.heavyMemoryMb, 64);
  });
}
