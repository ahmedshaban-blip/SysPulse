import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/solo_mode/data/shared_prefs_solo_selection_store.dart';
import '../../features/solo_mode/data/win32_solo_process_controller.dart';
import '../../features/solo_mode/domain/repositories/solo_process_controller.dart';
import '../../features/solo_mode/domain/repositories/solo_selection_store.dart';
import '../../features/solo_mode/presentation/cubit/solo_mode_cubit.dart';
import '../windows/win32_process_control_service.dart';
import '../windows/win32_process_service.dart';

/// Solo Mode on the real machine: the saved selection on disk, the existing
/// snapshot for the process list, the existing suspend engine for freezing.
void registerSoloDependencies(GetIt sl) {
  sl.registerLazySingleton<SoloSelectionStore>(
    () => SharedPrefsSoloSelectionStore(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<SoloProcessController>(
    () => Win32SoloProcessController(
      processService: sl<Win32ProcessService>(),
      controlService: sl<Win32ProcessControlService>(),
    ),
  );
  sl.registerLazySingleton<SoloModeCubit>(
    () => SoloModeCubit(
      controller: sl<SoloProcessController>(),
      store: sl<SoloSelectionStore>(),
    ),
  );
}
