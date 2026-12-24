import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/windows_update/domain/entities/windows_update_level.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';

/// The pause level uses Windows' own pause value and nothing else. A pause that
/// quietly disables a service would be a different, worse feature.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final DateTime clockStart = DateTime(2026, 12, 24, 9);

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('one week pauses until exactly seven days from now', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: services,
      now: () => clockStart,
    );
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(1);

    expect(cubit.state.pausedUntil, clockStart.add(const Duration(days: 7)));
    expect(cubit.state.level, WindowsUpdateLevel.paused);
    expect(cubit.state.statusMessage, contains('paused'));
  });

  test('five weeks is the longest pause on offer', () async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(5);

    expect(cubit.state.pausedUntil, clockStart.add(const Duration(days: 35)));
  });

  test('a pause length outside one to five weeks is clamped', () async {
    final WindowsUpdateCubit cubit = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(0);
    expect(cubit.state.pausedUntil, clockStart.add(const Duration(days: 7)));

    await cubit.pauseForWeeks(99);
    expect(cubit.state.pausedUntil, clockStart.add(const Duration(days: 35)));
  });

  test('pausing does not touch a single service', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(2);

    expect(services.calls, isEmpty);
    expect(services.startTypes['wuauserv']!.name, 'manual');
  });

  test('the pause survives a restart', () async {
    final WindowsUpdateCubit first =
        await openWindowsUpdate(services: FakeServiceControl());
    addTearDown(first.close);
    await first.pauseForWeeks(3);

    final WindowsUpdateCubit second =
        await openWindowsUpdate(services: FakeServiceControl());
    addTearDown(second.close);
    expect(second.state.level, WindowsUpdateLevel.paused);
    expect(second.state.pausedUntil, isNotNull);
  });

  test('restoring clears the pause and nothing else', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);
    await cubit.pauseForWeeks(4);

    await cubit.restore();

    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.pausedUntil, isNull);
    expect(cubit.state.statusMessage, contains('restored'));
    expect(services.calls, isEmpty);
  });

  test('a pause that has run out is reported as active, not as paused',
      () async {
    final WindowsUpdateCubit first = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart,
    );
    addTearDown(first.close);
    await first.pauseForWeeks(1);

    final WindowsUpdateCubit later = await openWindowsUpdate(
      services: FakeServiceControl(),
      now: () => clockStart.add(const Duration(days: 8)),
    );
    addTearDown(later.close);

    expect(later.state.level, WindowsUpdateLevel.active);
    expect(later.state.pausedUntil, isNull);
  });

  test('without elevation the pause is refused and says why', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services, elevated: false);
    addTearDown(cubit.close);

    await cubit.pauseForWeeks(2);

    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.pausedUntil, isNull);
    expect(cubit.state.errorMessage!.toLowerCase(), contains('administrator'));
  });
}
