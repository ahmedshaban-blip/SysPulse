/// Hands a URL to Windows. SysPulse never downloads or runs anything itself.
abstract class UpdateLauncher {
  Future<bool> open(String url);
}
