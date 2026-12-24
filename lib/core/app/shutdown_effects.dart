/// What a shutdown has to do to the outside world, behind a port so the
/// sequence can be tested without a window manager or a real process.
abstract class ShutdownEffects {
  /// Suspended apps are resumed before SysPulse goes away, so nothing is left
  /// frozen on the user's machine.
  Future<void> resumeSuspendedProcesses();

  Future<void> destroyWindows();

  /// Never returns.
  void exitApplication();
}
