import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/app_blocker/presentation/cubit/blocker_cubit.dart';
import '../../features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import '../../features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../features/process_manager/presentation/cubit/process_cubit.dart';
import '../../features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../ipc/multi_window_ipc_service.dart';
import '../windows/win32_app_blocker_service.dart';
import '../windows/win32_disk_cleaner_service.dart';
import '../windows/win32_privilege_service.dart';
import '../windows/win32_process_service.dart';
import '../windows/win32_ram_service.dart';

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
  sl.registerLazySingleton<MultiWindowIpcService>(
    () => MultiWindowIpcService(),
  );

  // Feature Cubits
  sl.registerLazySingleton<ProcessCubit>(
    () => ProcessCubit(
      processService: sl<Win32ProcessService>(),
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
      prefs: sl<SharedPreferences>(),
      ipcService: sl<MultiWindowIpcService>(),
    ),
  );
  sl.registerLazySingleton<CleanerCubit>(
    () => CleanerCubit(
      cleanerService: sl<Win32DiskCleanerService>(),
    ),
  );
  sl.registerLazySingleton<OverlayCubit>(
    () => OverlayCubit(
      prefs: sl<SharedPreferences>(),
      ipcService: sl<MultiWindowIpcService>(),
    ),
  );
}
