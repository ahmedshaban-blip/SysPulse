/// Keeps a copy of a service's whole key on disk before SysPulse writes to it,
/// so recovery never depends on this app still being installed or working.
abstract class WindowsUpdateKeyBackup {
  /// Exports the key with `reg export` and returns the file path, or null when
  /// the export could not be written.
  Future<String?> exportKey(String serviceName);
}
