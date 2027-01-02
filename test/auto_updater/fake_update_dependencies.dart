import 'dart:async';

import 'package:syspulse/features/auto_updater/domain/entities/app_version.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/release_repository.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_launcher.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_preferences_store.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';

/// GitHub answers with whatever the test says, and counts every ask, so a test
/// can prove the updater did not call it again.
class FakeReleaseRepository implements ReleaseRepository {
  FakeReleaseRepository({this.release});

  ReleaseInfo? release;

  /// When set, the fetch throws this: an offline socket, a timeout, anything.
  Object? error;

  /// When set, the fetch waits on it, so a test can inspect the checking state.
  Completer<void>? gate;

  int calls = 0;

  @override
  Future<ReleaseInfo?> fetchLatestRelease() async {
    calls++;
    final Completer<void>? held = gate;
    if (held != null) {
      await held.future;
    }
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    return release;
  }
}

/// The persisted facts, in memory. [writes] counts every save, so a test can
/// tell "nothing was stored" apart from "the same value was stored again".
class FakeUpdatePreferencesStore implements UpdatePreferencesStore {
  DateTime? lastCheck;
  DateTime? snooze;
  final Set<String> skipped = <String>{};
  int writes = 0;

  @override
  Future<DateTime?> lastCheckAt() async => lastCheck;

  @override
  Future<void> saveLastCheckAt(DateTime at) async {
    lastCheck = at;
    writes++;
  }

  @override
  Future<DateTime?> snoozeUntil() async => snooze;

  @override
  Future<void> saveSnoozeUntil(DateTime at) async {
    snooze = at;
    writes++;
  }

  @override
  Future<Set<String>> skippedVersions() async => skipped;

  @override
  Future<void> skipVersion(String version) async {
    skipped.add(version);
    writes++;
  }
}

/// Records what the updater asked Windows to open. Nothing else may happen
/// when the user picks Download.
class FakeUpdateLauncher implements UpdateLauncher {
  final List<String> opened = <String>[];
  final List<String> installed = <String>[];
  bool result = true;

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return result;
  }

  @override
  Future<bool> runInstaller(String path) async {
    installed.add(path);
    return result;
  }
}

/// A clock the test moves by hand; the updater never reads DateTime.now().
class FakeClock {
  FakeClock(this.value);

  DateTime value;

  DateTime now() => value;

  void advance(Duration by) => value = value.add(by);
}

/// A release the way the GitHub parser hands it to the cubit.
ReleaseInfo sampleRelease({
  String tag = 'v1.3.0',
  String? version,
  String notes = 'Fixed the tray popup freezing after sleep.',
  String? downloadUrl =
      'https://github.com/ahmedshaban-blip/SysPulse/releases/download/'
          'v1.3.0/SysPulse-1.3.0-setup.exe',
  bool isPrerelease = false,
}) {
  return ReleaseInfo(
    tag: tag,
    // The parser reads the version out of the tag; a test may override it.
    version: AppVersion.tryParse(version ?? tag),
    notes: notes,
    downloadUrl: downloadUrl,
    pageUrl: 'https://github.com/ahmedshaban-blip/SysPulse/releases/tag/$tag',
    isPrerelease: isPrerelease,
  );
}

/// One place that knows the cubit's constructor, so a signature change is a
/// one-line fix in the suite.
UpdateCubit buildUpdateCubit({
  required FakeReleaseRepository releases,
  required FakeUpdatePreferencesStore preferences,
  required FakeUpdateLauncher launcher,
  required DateTime Function() now,
  String currentVersion = '1.2.0+6',
  Duration startupDelay = Duration.zero,
  Duration? checkInterval,
}) {
  return UpdateCubit(
    releases: releases,
    preferences: preferences,
    launcher: launcher,
    currentVersion: currentVersion,
    now: now,
    startupDelay: startupDelay,
    checkInterval: checkInterval ?? const Duration(minutes: 1),
  );
}
