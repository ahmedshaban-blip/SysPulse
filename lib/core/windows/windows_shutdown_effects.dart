import 'dart:io';

import 'package:window_manager/window_manager.dart';

import '../../features/process_manager/presentation/cubit/process_cubit.dart';
import '../app/shutdown_effects.dart';

/// The real shutdown: resume frozen apps, take the window down, end the process.
class WindowsShutdownEffects implements ShutdownEffects {
  WindowsShutdownEffects({required ProcessCubit processes})
      : _processes = processes;

  final ProcessCubit _processes;

  @override
  Future<void> resumeSuspendedProcesses() async {
    _processes.resumeAllSuspended();
  }

  @override
  Future<void> destroyWindows() async {
    if (!Platform.isWindows) return;
    try {
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    } catch (_) {
      // The window is going away regardless; a missing manager is not fatal.
    }
  }

  @override
  void exitApplication() => exit(0);
}
