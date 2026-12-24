import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/windows_update/data/reg_export_key_backup.dart';
import '../../features/windows_update/data/registry_windows_update_registry_control.dart';
import '../../features/windows_update/data/schtasks_system_writer.dart';
import '../../features/windows_update/data/scm_windows_update_service_control.dart';
import '../../features/windows_update/data/shared_prefs_windows_update_store.dart';
import '../../features/windows_update/domain/repositories/windows_update_key_backup.dart';
import '../../features/windows_update/domain/repositories/windows_update_registry_control.dart';
import '../../features/windows_update/domain/repositories/windows_update_service_control.dart';
import '../../features/windows_update/domain/repositories/windows_update_system_writer.dart';
import '../../features/windows_update/domain/repositories/windows_update_store.dart';
import '../../features/windows_update/presentation/cubit/windows_update_cubit.dart';
import '../windows/win32_privilege_service.dart';

/// Windows Update: the record on disk, the five services through the SCM code
/// the Services Manager already uses, and the app's own elevation answer.
void registerWindowsUpdateDependencies(GetIt sl) {
  sl.registerLazySingleton<WindowsUpdateStore>(
    () => SharedPrefsWindowsUpdateStore(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<WindowsUpdateServiceControl>(
    () => ScmWindowsUpdateServiceControl(),
  );
  sl.registerLazySingleton<WindowsUpdateRegistryControl>(
    () => const RegistryWindowsUpdateRegistryControl(),
  );
  sl.registerLazySingleton<WindowsUpdateSystemWriter>(
    () => SchTasksSystemWriter(),
  );
  sl.registerLazySingleton<WindowsUpdateKeyBackup>(
    () => RegExportKeyBackup(),
  );
  sl.registerLazySingleton<WindowsUpdateCubit>(
    () => WindowsUpdateCubit(
      store: sl<WindowsUpdateStore>(),
      services: sl<WindowsUpdateServiceControl>(),
      isElevated: () => sl<Win32PrivilegeService>().isElevated(),
      registry: sl<WindowsUpdateRegistryControl>(),
      system: sl<WindowsUpdateSystemWriter>(),
      backup: sl<WindowsUpdateKeyBackup>(),
    ),
  );
}
