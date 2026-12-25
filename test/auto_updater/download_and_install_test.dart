import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/domain/entities/app_version.dart';
import 'package:syspulse/features/auto_updater/domain/entities/download_progress.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_info.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/release_repository.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_downloader.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_launcher.dart';
import 'package:syspulse/features/auto_updater/domain/repositories/update_preferences_store.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_cubit.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

const String _computed =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _digest = 'sha256:$_computed';

class _Releases implements ReleaseRepository {
  _Releases(this.release);
  final ReleaseInfo release;
  @override
  Future<ReleaseInfo?> fetchLatestRelease() async => release;
}

class _Prefs implements UpdatePreferencesStore {
  @override
  Future<DateTime?> lastCheckAt() async => null;
  @override
  Future<void> saveLastCheckAt(DateTime at) async {}
  @override
  Future<DateTime?> snoozeUntil() async => null;
  @override
  Future<void> saveSnoozeUntil(DateTime at) async {}
  @override
  Future<Set<String>> skippedVersions() async => <String>{};
  @override
  Future<void> skipVersion(String version) async {}
}

class _Launcher implements UpdateLauncher {
  int runs = 0;
  String? ranPath;
  @override
  Future<bool> open(String url) async => true;
  @override
  Future<bool> runInstaller(String path) async {
    runs++;
    ranPath = path;
    return true;
  }
}

class _Downloader implements UpdateDownloader {
  _Downloader({required this.content, this.cancelAfterChunk = false});
  final String content;
  final bool cancelAfterChunk;
  bool sawCancel = false;

  @override
  Future<File> download(
    String url, {
    required void Function(DownloadProgress progress) onProgress,
    required bool Function() isCancelled,
  }) async {
    onProgress(DownloadProgress(
      received: content.length ~/ 2,
      total: content.length,
      bytesPerSecond: 1024,
    ));
    if (cancelAfterChunk) {
      while (!isCancelled()) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      sawCancel = true;
      throw const DownloadCancelled();
    }
    final File file = File(
      '${Directory.systemTemp.path}/syspulse_update_test_${content.length}.exe',
    );
    await file.writeAsString(content);
    onProgress(DownloadProgress(received: content.length, total: content.length));
    return file;
  }

  @override
  Future<String> sha256Of(File file) async => _computed;
}

ReleaseInfo _release({String? digest = _digest, int? size = 8}) => ReleaseInfo(
      tag: 'v9.9.9',
      version: AppVersion.tryParse('v9.9.9'),
      notes: '',
      downloadUrl: 'https://example.invalid/SysPulse-Setup-v9.9.9.exe',
      assetSize: size,
      assetDigest: digest,
    );

UpdateCubit _cubit({
  required ReleaseInfo release,
  required UpdateDownloader downloader,
  required _Launcher launcher,
}) =>
    UpdateCubit(
      releases: _Releases(release),
      preferences: _Prefs(),
      launcher: launcher,
      downloader: downloader,
      currentVersion: '1.0.0+1',
      now: () => DateTime(2026, 12, 25, 15),
      startupDelay: Duration.zero,
    );

void main() {
  test('a verified download ends in the installer being started', () async {
    final _Launcher launcher = _Launcher();
    final _Downloader downloader = _Downloader(content: 'abcdefgh');
    final UpdateCubit cubit = _cubit(
      release: _release(digest: _digest),
      downloader: downloader,
      launcher: launcher,
    );
    addTearDown(cubit.close);

    await cubit.checkNow();
    await cubit.downloadAndInstall();

    expect(cubit.state.phase, DownloadPhase.installing);
    expect(launcher.runs, 1);
    expect(cubit.state.downloadFailure, DownloadFailure.none);
  });

  test('progress reaches the state while the bytes arrive', () async {
    final UpdateCubit cubit = _cubit(
      release: _release(digest: _digest),
      downloader: _Downloader(content: 'abcdefgh'),
      launcher: _Launcher(),
    );
    addTearDown(cubit.close);
    final List<int> seen = <int>[];
    cubit.stream.listen((UpdateState s) {
      if (s.progress != null) seen.add(s.progress!.received);
    });

    await cubit.checkNow();
    await cubit.downloadAndInstall();

    expect(seen, isNotEmpty);
    expect(seen.last, 8);
  });

  test('a digest that does not match is refused and never runs', () async {
    final _Launcher launcher = _Launcher();
    final UpdateCubit cubit = _cubit(
      release: _release(digest: 'sha256:${'0' * 64}'),
      downloader: _Downloader(content: 'abcdefgh'),
      launcher: launcher,
    );
    addTearDown(cubit.close);

    await cubit.checkNow();
    await cubit.downloadAndInstall();

    expect(cubit.state.phase, DownloadPhase.failed);
    expect(cubit.state.downloadFailure, DownloadFailure.digest);
    expect(launcher.runs, 0);
  });

  test('a size that does not match the release is refused too', () async {
    final _Launcher launcher = _Launcher();
    final UpdateCubit cubit = _cubit(
      release: _release(digest: _digest, size: 999),
      downloader: _Downloader(content: 'abcdefgh'),
      launcher: launcher,
    );
    addTearDown(cubit.close);

    await cubit.checkNow();
    await cubit.downloadAndInstall();

    expect(cubit.state.downloadFailure, DownloadFailure.size);
    expect(launcher.runs, 0);
  });

  test('a release with no published digest is not run either', () async {
    final _Launcher launcher = _Launcher();
    final UpdateCubit cubit = _cubit(
      release: _release(digest: null),
      downloader: _Downloader(content: 'abcdefgh'),
      launcher: launcher,
    );
    addTearDown(cubit.close);

    await cubit.checkNow();
    await cubit.downloadAndInstall();

    expect(cubit.state.downloadFailure, DownloadFailure.digest);
    expect(launcher.runs, 0);
  });

  test('cancelling stops the transfer and starts nothing', () async {
    final _Launcher launcher = _Launcher();
    final _Downloader downloader =
        _Downloader(content: 'abcdefgh', cancelAfterChunk: true);
    final UpdateCubit cubit = _cubit(
      release: _release(digest: _digest),
      downloader: downloader,
      launcher: launcher,
    );
    addTearDown(cubit.close);

    await cubit.checkNow();
    final Future<void> running = cubit.downloadAndInstall();
    cubit.cancelDownload();
    await running;

    expect(cubit.state.phase, DownloadPhase.cancelled);
    expect(launcher.runs, 0);
    expect(downloader.sawCancel, isTrue);
  });
}
