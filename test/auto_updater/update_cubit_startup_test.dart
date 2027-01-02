import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

import 'fake_update_dependencies.dart';

void main() {
  late FakeReleaseRepository releases;
  late FakeUpdatePreferencesStore preferences;
  late FakeUpdateLauncher launcher;
  late FakeClock clock;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 24, 3, 30));
    releases = FakeReleaseRepository(release: sampleRelease());
    preferences = FakeUpdatePreferencesStore();
    launcher = FakeUpdateLauncher();
  });

  UpdateCubit launch({
    String currentVersion = '1.2.0+6',
    Duration startupDelay = Duration.zero,
  }) {
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
      currentVersion: currentVersion,
      startupDelay: startupDelay,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  testWidgets('the launch check asks straight away, with no delay',
      (WidgetTester tester) async {
    // No startupDelay is passed: this is the shipped default, and it is zero.
    final UpdateCubit cubit = UpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      currentVersion: '1.2.0+6',
      now: clock.now,
    );
    addTearDown(cubit.close);

    final Future<void> startup = cubit.checkOnStartup();
    await tester.pump();
    await startup;

    expect(releases.calls, 1, reason: 'opening the app is the user asking');
    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });

  test('the first launch asks GitHub once', () async {
    final UpdateCubit cubit = launch();

    await cubit.checkOnStartup();

    expect(releases.calls, 1);
    expect(preferences.lastCheck, clock.value);
  });

  test('every launch asks, even minutes after the last check', () async {
    preferences.lastCheck = clock.value.subtract(const Duration(minutes: 5));

    final UpdateCubit cubit = launch();
    await cubit.checkOnStartup();

    expect(releases.calls, 1,
        reason: 'the launch check no longer consults the last check');
    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });

  test('the periodic check still uses the one minute gate', () async {
    preferences.lastCheck = clock.value.subtract(const Duration(seconds: 30));

    final UpdateCubit cubit = launch();
    await cubit.checkIfDue();

    expect(releases.calls, 0, reason: 'inside the interval nothing is asked');

    preferences.lastCheck = clock.value.subtract(const Duration(minutes: 2));
    await cubit.checkIfDue();

    expect(releases.calls, 1);
  });

  test('a snooze keeps the app quiet for the whole week', () async {
    preferences.snooze = clock.value.add(const Duration(days: 7));

    final UpdateCubit cubit = launch();
    await cubit.checkOnStartup();

    expect(releases.calls, 0, reason: 'a snooze is not worth a network call');
    expect(cubit.state.status, UpdateStatus.idle);
  });

  test('the check runs again once the snooze has run out', () async {
    preferences.snooze = clock.value.subtract(const Duration(minutes: 1));

    final UpdateCubit cubit = launch();
    await cubit.checkOnStartup();

    expect(releases.calls, 1);
    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });

  test('two checks started together ask GitHub once', () async {
    releases.gate = Completer<void>();
    final UpdateCubit cubit = launch();

    final Future<void> first = cubit.check();
    // Let the cubit get as far as the fetch before looking at its state.
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.status, UpdateStatus.checking);
    await cubit.check();
    expect(releases.calls, 1);

    releases.gate!.complete();
    await first;
    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });
}
