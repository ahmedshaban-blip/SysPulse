import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

import 'fake_update_dependencies.dart';

/// A check that fails must look exactly like a check that found nothing: no
/// dialog, no message, and the app keeps running.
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

  UpdateCubit launch() {
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('offline is silent: no dialog and no error state', () async {
    releases.release = null;
    final UpdateCubit cubit = launch();

    await cubit.checkOnStartup();

    expect(cubit.state.status, UpdateStatus.idle);
    expect(cubit.state.release, isNull);
    expect(cubit.state.isDialogVisible, isFalse);
  });

  test('a repository that throws anyway does not reach the app', () async {
    releases.error = const SocketException('Network is unreachable');
    final UpdateCubit cubit = launch();

    await expectLater(cubit.checkOnStartup(), completes);

    expect(cubit.state.status, UpdateStatus.idle);
    expect(cubit.state.release, isNull);
  });

  test('a failed attempt is silent and the next launch asks again', () async {
    releases.release = null;
    final UpdateCubit first = launch();
    await first.checkOnStartup();
    expect(preferences.lastCheck, clock.value);
    expect(first.state.status, UpdateStatus.idle,
        reason: 'a failed check leaves nothing for the user to see');

    // Every launch asks now, so ten minutes later the app tries again.
    clock.advance(const Duration(minutes: 10));
    final UpdateCubit second = launch();
    await second.checkOnStartup();

    expect(releases.calls, 2);
    expect(second.state.status, UpdateStatus.idle);
  });

  test('a failure does not stop the next hour\'s check from finding the update',
      () async {
    releases.release = null;
    await launch().checkOnStartup();
    expect(releases.calls, 1);

    clock.advance(const Duration(hours: 1));
    releases.release = sampleRelease(tag: 'v1.3.0');
    final UpdateCubit nextHour = launch();
    await nextHour.checkOnStartup();

    expect(releases.calls, 2);
    expect(nextHour.state.status, UpdateStatus.updateAvailable);
  });

  test('a malformed release is silent, not a broken dialog', () async {
    releases.release = sampleRelease(tag: 'nightly', version: null);
    final UpdateCubit cubit = launch();

    await cubit.checkOnStartup();

    expect(cubit.state.status, UpdateStatus.idle);
    expect(cubit.state.isDialogVisible, isFalse);
  });

  test('the checking state is left behind after a failure', () async {
    releases.error = const SocketException('Network is unreachable');
    final UpdateCubit cubit = launch();

    await cubit.check();

    expect(cubit.state.status, isNot(UpdateStatus.checking));
  });
}
