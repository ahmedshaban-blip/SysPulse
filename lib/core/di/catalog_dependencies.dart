import 'package:get_it/get_it.dart';

import '../../features/apps_manager/data/app_leftovers_service.dart';
import '../../features/apps_manager/data/restore_point_service.dart';
import '../../features/apps_manager/data/win32_app_uninstaller.dart';
import '../../features/apps_manager/data/win32_installed_apps_repository.dart';
import '../../features/apps_manager/domain/repositories/installed_apps_repository.dart';
import '../../features/apps_manager/presentation/cubit/apps_manager_cubit.dart';
import '../../features/services_manager/data/win32_services_repository.dart';
import '../../features/services_manager/domain/repositories/services_repository.dart';
import '../../features/services_manager/presentation/cubit/services_manager_cubit.dart';
import '../windows/appx_package_reader.dart';
import '../windows/registry_key_reader.dart';
import '../windows/scm_service_api.dart';
import '../windows/scm_service_control.dart';
import '../windows/uninstall_key_reader.dart';
import '../windows/win32_privilege_service.dart';

/// Dependency graph for the two SYSTEM CATALOG screens. Kept out of the main
/// container so neither file grows past what one person can read in a sitting.
void registerCatalogDependencies(GetIt sl) {
  // Services Manager.
  sl.registerLazySingleton<ScmServiceApi>(() => const ScmServiceApi());
  sl.registerLazySingleton<ScmServiceControl>(() => ScmServiceControl());
  sl.registerLazySingleton<ServicesRepository>(
    () => Win32ServicesRepository(
      api: sl<ScmServiceApi>(),
      control: sl<ScmServiceControl>(),
      privilegeService: sl<Win32PrivilegeService>(),
    ),
  );
  sl.registerLazySingleton<ServicesManagerCubit>(
    () => ServicesManagerCubit(repository: sl<ServicesRepository>()),
  );

  // Apps Manager.
  sl.registerLazySingleton<RegistryKeyReader>(() => RegistryKeyReader());
  sl.registerLazySingleton<UninstallKeyReader>(
    () => UninstallKeyReader(registry: sl<RegistryKeyReader>()),
  );
  sl.registerLazySingleton<AppxPackageReader>(() => const AppxPackageReader());
  sl.registerLazySingleton<Win32AppUninstaller>(
      () => const Win32AppUninstaller());
  sl.registerLazySingleton<AppLeftoversService>(
      () => const AppLeftoversService());
  sl.registerLazySingleton<RestorePointService>(() => RestorePointService());
  sl.registerLazySingleton<InstalledAppsRepository>(
    () => Win32InstalledAppsRepository(
      uninstallKeyReader: sl<UninstallKeyReader>(),
      appxReader: sl<AppxPackageReader>(),
      uninstaller: sl<Win32AppUninstaller>(),
      leftoversService: sl<AppLeftoversService>(),
      restorePointService: sl<RestorePointService>(),
      privilegeService: sl<Win32PrivilegeService>(),
    ),
  );
  sl.registerLazySingleton<AppsManagerCubit>(
    () => AppsManagerCubit(repository: sl<InstalledAppsRepository>()),
  );
}
