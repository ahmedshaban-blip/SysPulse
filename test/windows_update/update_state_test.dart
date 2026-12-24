import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/windows_update/domain/entities/windows_update_level.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';

/// What the page states: which level is in effect right now, and what the app
/// knows about how it got there.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime clockStart = DateTime(2026, 12, 24, 9);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('a fresh machine is active, not paused and not disabled', () async {
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: FakeServiceControl());
    addTearDown(cubit.close);

    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.pausedUntil, isNull);
    expect(cubit.state.disabledSince, isNull);
  });

  test('the state carries whether the app is elevated', () async {
    final WindowsUpdateCubit elevated =
        await openWindowsUpdate(services: FakeServiceControl());
    addTearDown(elevated.close);
    final WindowsUpdateCubit plain = await openWindowsUpdate(
      services: FakeServiceControl(),
      elevated: false,
    );
    addTearDown(plain.close);

    expect(elevated.state.isElevated, isTrue);
    expect(plain.state.isElevated, isFalse);
  });

  test('disabled services win over a pause when both are in effect', () async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(2);
    await cubit.disableServices();

    expect(cubit.state.level, WindowsUpdateLevel.servicesDisabled);
    expect(cubit.state.pausedUntil, isNotNull);
  });

  test('restoring the services falls back to the pause that is still set',
      () async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(cubit.close);
    await cubit.pauseForWeeks(3);
    await cubit.disableServices();

    await cubit.restore();

    expect(cubit.state.level, WindowsUpdateLevel.paused);
    expect(cubit.state.pausedUntil, clockStart.add(const Duration(days: 21)));
    expect(cubit.state.disabledSince, isNull);
  });

  test('pausing while services are disabled keeps the stronger level',
      () async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(cubit.close);
    await cubit.disableServices();

    await cubit.pauseForWeeks(1);

    expect(cubit.state.level, WindowsUpdateLevel.servicesDisabled);
    expect(cubit.state.pausedUntil, isNotNull);
  });

  test('the level survives a restart in every case', () async {
    final WindowsUpdateCubit paused = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(paused.close);
    await paused.pauseForWeeks(2);

    final WindowsUpdateCubit reopened = await openWindowsUpdate(
        services: FakeServiceControl(), now: () => clockStart);
    addTearDown(reopened.close);
    expect(reopened.state.level, WindowsUpdateLevel.paused);

    await reopened.disableServices();
    final WindowsUpdateCubit again = await openWindowsUpdate(
        services: FakeServiceControl(), now: () => clockStart);
    addTearDown(again.close);
    expect(again.state.level, WindowsUpdateLevel.servicesDisabled);
  });
}
