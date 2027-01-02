import 'dart:math';

import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auto_updater/data/github_release_repository.dart';
import '../../features/auto_updater/data/http_update_downloader.dart';
import '../../features/auto_updater/data/io_release_http_client.dart';
import '../../features/auto_updater/data/release_http_client.dart';
import '../../features/auto_updater/data/shared_prefs_update_preferences_store.dart';
import '../../features/auto_updater/data/url_launcher_update_launcher.dart';
import '../../features/auto_updater/domain/repositories/release_repository.dart';
import '../../features/auto_updater/domain/repositories/update_downloader.dart';
import '../../features/auto_updater/domain/repositories/update_launcher.dart';
import '../../features/auto_updater/domain/repositories/update_preferences_store.dart';
import '../../features/auto_updater/presentation/cubit/update_cubit.dart';

/// Dependency graph for the auto-updater. Kept beside the other small graphs
/// so the main container stays readable.
Future<void> registerUpdaterDependencies(GetIt sl) async {
  final String runningVersion = await _runningVersion();

  sl.registerLazySingleton<ReleaseHttpClient>(
      () => const IoReleaseHttpClient());
  sl.registerLazySingleton<ReleaseRepository>(
    () => GithubReleaseRepository(client: sl<ReleaseHttpClient>()),
  );
  sl.registerLazySingleton<UpdatePreferencesStore>(
    () => SharedPrefsUpdatePreferencesStore(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<UpdateLauncher>(
    () => const UrlLauncherUpdateLauncher(),
  );
  sl.registerLazySingleton<UpdateDownloader>(() => HttpUpdateDownloader());
  sl.registerLazySingleton<UpdateCubit>(
    () => UpdateCubit(
      releases: sl<ReleaseRepository>(),
      preferences: sl<UpdatePreferencesStore>(),
      launcher: sl<UpdateLauncher>(),
      downloader: sl<UpdateDownloader>(),
      currentVersion: runningVersion,
      now: DateTime.now,
      // Up to twenty seconds of spread, so a hundred machines that all start
      // at nine o'clock do not ask the same file in the same second. It does
      // not change the cadence: the gap is still about a minute.
      jitter: () => Duration(seconds: Random().nextInt(21)),
    ),
  );
}

/// The version the build stamped in. A build without one can still start; it
/// simply treats every published release as newer.
Future<String> _runningVersion() async {
  try {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return info.version;
  } catch (_) {
    return '0.0.0';
  }
}
