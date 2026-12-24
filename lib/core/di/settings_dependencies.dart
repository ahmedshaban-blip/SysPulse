import 'dart:io';

import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/settings/data/file_log_archive.dart';
import '../../features/settings/data/registry_startup_registration.dart';
import '../../features/settings/data/shared_prefs_settings_store.dart';
import '../../features/settings/domain/repositories/log_archive.dart';
import '../../features/settings/domain/repositories/settings_store.dart';
import '../../features/settings/domain/repositories/startup_registration.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';

/// Dependency graph for the settings screen. The log folder is resolved once
/// here, so the path the Advanced section prints is the path clear and export
/// actually touch.
Future<void> registerSettingsDependencies(GetIt sl) async {
  final String logPath = await _logPath();

  sl.registerLazySingleton<SettingsStore>(
    () => SharedPrefsSettingsStore(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<StartupRegistration>(
    () => RegistryStartupRegistration(),
  );
  sl.registerLazySingleton<LogArchive>(
    () => FileLogArchive(directoryOverride: Directory(logPath)),
  );
  sl.registerLazySingleton<SettingsCubit>(
    () => SettingsCubit(
      store: sl<SettingsStore>(),
      startup: sl<StartupRegistration>(),
      logs: sl<LogArchive>(),
      logPath: logPath,
    ),
  );
}

/// The app's log folder. A build without a support directory still starts; it
/// simply reports an empty path instead of a guess.
Future<String> _logPath() async {
  try {
    final Directory support = await getApplicationSupportDirectory();
    return p.join(support.path, 'logs');
  } catch (_) {
    return '';
  }
}
