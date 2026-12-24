import '../entities/solo_process.dart';

/// The machine, behind a port: what is running, and how to stop it.
abstract class SoloProcessController {
  Future<List<SoloProcess>> runningProcesses();

  /// Suspends every thread of every process with this name.
  Future<bool> freeze(String executableName);

  Future<bool> unfreeze(String executableName);

  /// Ends one process. Not reversible.
  Future<bool> close(int pid);
}
