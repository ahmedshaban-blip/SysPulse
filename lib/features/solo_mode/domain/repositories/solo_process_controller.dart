import '../entities/solo_process.dart';

/// The machine, behind a port: what is running, and how to stop it.
abstract class SoloProcessController {
  Future<List<SoloProcess>> runningProcesses();

  /// Suspends every thread of every process with this name.
  Future<bool> freeze(String executableName);

  /// Freezes a whole set from ONE enumeration of the machine, so starting a
  /// session over thirty apps costs one snapshot instead of thirty. Returns
  /// executable -> whether anything was actually suspended.
  Future<Map<String, bool>> freezeAll(List<String> executableNames);

  Future<bool> unfreeze(String executableName);

  /// Ends one process. Not reversible.
  Future<bool> close(int pid);
}
