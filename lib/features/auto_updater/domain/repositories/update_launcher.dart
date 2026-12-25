/// Hands a URL to Windows. SysPulse never downloads or runs anything itself.
abstract class UpdateLauncher {
  Future<bool> open(String url);

  /// Starts the installer this app downloaded, once SysPulse has stepped
  /// aside. Returns false when Windows would not start it.
  Future<bool> runInstaller(String path);
}
