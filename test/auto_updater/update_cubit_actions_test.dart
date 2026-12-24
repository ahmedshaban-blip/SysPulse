import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

import 'fake_update_dependencies.dart';

/// The three buttons in the dialog, and what each one is allowed to do.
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

  Future<UpdateCubit> launchShowingUpdate() async {
    final UpdateCubit cubit = launch();
    await cubit.check();
    expect(cubit.state.status, UpdateStatus.updateAvailable);
    return cubit;
  }

  test('Download opens the installer asset and closes the dialog', () async {
    final UpdateCubit cubit = await launchShowingUpdate();

    await cubit.openDownload();

    expect(launcher.opened, <String>[
      'https://github.com/ahmedshaban-blip/SysPulse/releases/download/'
          'v1.3.0/SysPulse-1.3.0-setup.exe',
    ]);
    expect(cubit.state.status, UpdateStatus.dismissed);
  });

  test('Download never fetches or installs anything by itself', () async {
    final UpdateCubit cubit = await launchShowingUpdate();
    final int checksBefore = releases.calls;
    final int writesBefore = preferences.writes;

    await cubit.openDownload();

    expect(releases.calls, checksBefore, reason: 'no download in the app');
    expect(preferences.writes, writesBefore,
        reason: 'a tap on Download remembers nothing');
  });

  test('Download with no asset does nothing and keeps the dialog open',
      () async {
    releases.release = sampleRelease(tag: 'v1.3.0', downloadUrl: null);
    final UpdateCubit cubit = await launchShowingUpdate();

    await cubit.openDownload();

    expect(launcher.opened, isEmpty);
    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });

  test('Later snoozes for exactly a week and closes the dialog', () async {
    final UpdateCubit cubit = await launchShowingUpdate();

    await cubit.snooze();

    expect(preferences.snooze, clock.value.add(const Duration(days: 7)));
    expect(cubit.state.status, UpdateStatus.dismissed);
    expect(cubit.state.snoozedUntil, clock.value.add(const Duration(days: 7)));
  });

  test('a snooze survives the next launch', () async {
    await (await launchShowingUpdate()).snooze();

    clock.advance(const Duration(days: 6));
    final UpdateCubit relaunched = launch();
    await relaunched.checkOnStartup();

    expect(releases.calls, 1);
    expect(relaunched.state.status, UpdateStatus.idle);
  });

  test('Skip stores the bare version and closes the dialog', () async {
    final UpdateCubit cubit = await launchShowingUpdate();

    await cubit.skipVersion();

    expect(preferences.skipped, <String>{'1.3.0'});
    expect(cubit.state.status, UpdateStatus.dismissed);
  });

  test('a skipped version is never offered again', () async {
    await (await launchShowingUpdate()).skipVersion();

    clock.advance(const Duration(days: 30));
    final UpdateCubit later = launch();
    await later.check();

    expect(later.state.status, UpdateStatus.idle);
  });

  test('a version newer than the skipped one is offered again', () async {
    await (await launchShowingUpdate()).skipVersion();

    clock.advance(const Duration(days: 30));
    releases.release = sampleRelease(tag: 'v1.3.1', version: '1.3.1');
    final UpdateCubit later = launch();
    await later.check();

    expect(later.state.status, UpdateStatus.updateAvailable);
  });

  test('closing the dialog remembers nothing, so it can come back next launch',
      () async {
    final UpdateCubit cubit = await launchShowingUpdate();
    final int writesBefore = preferences.writes;

    cubit.closeDialog();

    expect(cubit.state.status, UpdateStatus.dismissed);
    expect(preferences.writes, writesBefore);
  });
}
