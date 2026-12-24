import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/domain/entities/app_version.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

import 'fake_update_dependencies.dart';

/// What the dialog does and does not appear for. The running build is
/// 1.2.0+6 throughout, which is what pubspec.yaml says today.
void main() {
  late FakeReleaseRepository releases;
  late FakeUpdatePreferencesStore preferences;
  late FakeUpdateLauncher launcher;
  late FakeClock clock;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 24, 3, 30));
    releases = FakeReleaseRepository();
    preferences = FakeUpdatePreferencesStore();
    launcher = FakeUpdateLauncher();
  });

  Future<UpdateState> check(String tag) async {
    releases.release = sampleRelease(tag: tag);
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
    );
    addTearDown(cubit.close);
    await cubit.check();
    return cubit.state;
  }

  test('a newer tag opens the dialog with the version and the notes', () async {
    final UpdateState state = await check('v1.3.0');

    expect(state.status, UpdateStatus.updateAvailable);
    expect(state.release!.version, AppVersion.tryParse('1.3.0'));
    expect(state.release!.notes, contains('tray popup'));
    expect(state.isDialogVisible, isTrue);
  });

  test('1.10.0 counts as newer than 1.9.9, not as a string', () async {
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
      currentVersion: '1.9.9',
    );
    addTearDown(cubit.close);
    releases.release = sampleRelease(tag: 'v1.10.0');

    await cubit.check();

    expect(cubit.state.status, UpdateStatus.updateAvailable);
  });

  test('the same version stays silent', () async {
    expect((await check('v1.2.0')).status, UpdateStatus.idle);
  });

  test('an older version stays silent', () async {
    expect((await check('v1.1.9')).status, UpdateStatus.idle);
  });

  test('a tag without the v prefix compares equal, not newer', () async {
    expect((await check('1.2.0')).status, UpdateStatus.idle);
  });

  test('the tag without a build number is not newer than the running build',
      () async {
    // pubspec says 1.2.0+6 and the tag says v1.2.0: same release, no dialog.
    expect((await check('v1.2.0')).status, UpdateStatus.idle);
  });

  test('a prerelease flag is never offered', () async {
    releases.release = sampleRelease(tag: 'v1.3.0', isPrerelease: true);
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
    );
    addTearDown(cubit.close);

    await cubit.check();

    expect(cubit.state.status, UpdateStatus.idle);
  });

  test('a prerelease tag is never offered', () async {
    expect((await check('v1.3.0-beta.1')).status, UpdateStatus.idle);
  });

  test('an unparsable tag is never offered', () async {
    expect((await check('nightly')).status, UpdateStatus.idle);
  });

  test('an unparsable running version stops before the network call',
      () async {
    releases.release = sampleRelease(tag: 'v1.3.0');
    final UpdateCubit cubit = buildUpdateCubit(
      releases: releases,
      preferences: preferences,
      launcher: launcher,
      now: clock.now,
      currentVersion: 'dev-build',
    );
    addTearDown(cubit.close);

    await cubit.check();

    expect(releases.calls, 0);
    expect(cubit.state.status, UpdateStatus.idle);
  });
}
