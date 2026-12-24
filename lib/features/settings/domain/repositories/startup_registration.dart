/// SysPulse's own start-with-Windows entry, as the registry really has it.
abstract class StartupRegistration {
  Future<bool> isEnabled();

  /// Returns false when Windows refused the write, so the screen can say so
  /// instead of showing a switch that lies.
  Future<bool> setEnabled(bool enabled);
}
