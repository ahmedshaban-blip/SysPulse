import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/app_blocker/presentation/cubit/blocker_cubit.dart';
import '../../features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import '../../features/focus_mode/presentation/cubit/focus_mode_cubit.dart';
import '../../features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../features/port_monitor/presentation/cubit/port_monitor_cubit.dart';
import '../../features/process_manager/presentation/cubit/process_cubit.dart';
import '../../features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../features/services_manager/data/win32_services_repository.dart';
import '../../features/services_manager/domain/repositories/services_repository.dart';
import '../../features/services_manager/presentation/cubit/services_manager_cubit.dart';
import '../ipc/multi_window_ipc_service.dart';
import '../windows/win32_app_blocker_service.dart';
import '../windows/win32_disk_cleaner_service.dart';
import '../windows/win32_large_file_hunter_service.dart';
import '../windows/win32_port_monitor_service.dart';
import '../windows/win32_power_plan_service.dart';
import '../windows/win32_privilege_service.dart';
import '../windows/win32_process_control_service.dart';
import '../windows/win32_process_service.dart';
import '../windows/win32_ram_service.dart';
import '../windows/scm_service_api.dart';
import '../windows/scm_service_control.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  if (sl.isRegistered<SharedPreferences>()) return;

  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  // Core Windows Native Services
  sl.registerLazySingleton<Win32PrivilegeService>(
    () => Win32PrivilegeService(),
  );
  sl.registerLazySingleton<Win32ProcessService>(
    () => Win32ProcessService(),
  );
  sl.registerLazySingleton<Win32ProcessControlService>(
    () => Win32ProcessControlService(),
  );
  sl.registerLazySingleton<Win32PowerPlanService>(
    () => Win32PowerPlanService(),
  );
  sl.registerLazySingleton<Win32RamService>(
    () => Win32RamService(processService: sl<Win32ProcessService>()),
  );
  sl.registerLazySingleton<Win32AppBlockerService>(
    () => Win32AppBlockerService(
      prefs: sl<SharedPreferences>(),
      processService: sl<Win32ProcessService>(),
      privilegeService: sl<Win32PrivilegeService>(),
    ),
  );
  sl.registerLazySingleton<Win32DiskCleanerService>(
    () => Win32DiskCleanerService(),
  );
  sl.registerLazySingleton<Win32LargeFileHunterService>(
    () => Win32LargeFileHunterService(),
  );
  sl.registerLazySingleton<Win32PortMonitorService>(
    () => Win32PortMonitorService(processService: sl<Win32ProcessService>()),
  );
  sl.registerLazySingleton<ScmServiceApi>(() => const ScmServiceApi());
  sl.registerLazySingleton<ScmServiceControl>(() => ScmServiceControl());
  sl.registerLazySingleton<ServicesRepository>(
    () => Win32ServicesRepository(
      api: sl<ScmServiceApi>(),
      control: sl<ScmServiceControl>(),
      privilegeService: sl<Win32PrivilegeService>(),
    ),
  );
  sl.registerLazySingleton<MultiWindowIpcService>(
    () => MultiWindowIpcService(),
  );

  // Feature Cubits
  sl.registerLazySingleton<ProcessCubit>(
    () => ProcessCubit(
      processService: sl<Win32ProcessService>(),
      controlService: sl<Win32ProcessControlService>(),
      ipcService: sl<MultiWindowIpcService>(),
    ),
  );
  sl.registerLazySingleton<BlockerCubit>(
    () => BlockerCubit(
      blockerService: sl<Win32AppBlockerService>(),
    ),
  );
  sl.registerLazySingleton<OptimizerCubit>(
    () => OptimizerCubit(
      ramService: sl<Win32RamService>(),
      processService: sl<Win32ProcessService>(),
      powerPlanService: sl<Win32PowerPlanService>(),
      prefs: sl<SharedPreferences>(),
      ipcService: sl<MultiWindowIpcService>(),
    ),
  );
  sl.registerLazySingleton<CleanerCubit>(
    () => CleanerCubit(
      cleanerService: sl<Win32DiskCleanerService>(),
      hunterService: sl<Win32LargeFileHunterService>(),
    ),
  );
  sl.registerLazySingleton<PortMonitorCubit>(
    () => PortMonitorCubit(
      portService: sl<Win32PortMonitorService>(),
    ),
  );
  sl.registerLazySingleton<FocusModeCubit>(
    () => FocusModeCubit(
      prefs: sl<SharedPreferences>(),
      powerPlanService: sl<Win32PowerPlanService>(),
    ),
  );
  sl.registerLazySingleton<ServicesManagerCubit>(
    () => ServicesManagerCubit(repository: sl<ServicesRepository>()),
  );
  sl.registerLazySingleton<OverlayCubit>(
    () => OverlayCubit(
      prefs: sl<SharedPreferences>(),
      ipcService: sl<MultiWindowIpcService>(),
    ),
  );
}
