import 'shutdown_effects.dart';

/// What a close request did.
enum CloseOutcome {
  /// The window went to the tray and SysPulse keeps running.
  hidToTray,

  /// SysPulse is exiting.
  shuttingDown,
}

/// The one place that decides between "hide to the tray" and "quit".
///
/// The title bar's X hides; a real close request (Alt+F4, the taskbar, an
/// installer) quits. A close request that arrives while the window is already in
/// the tray always quits, which is what makes an installer able to stop a
/// background SysPulse instead of waiting on it forever.
class ShutdownCoordinator {
  ShutdownCoordinator({required this.effects});

  final ShutdownEffects effects;

  bool _shuttingDown = false;

  bool get isShuttingDown => _shuttingDown;

  /// A window close request. The caller hides the window on [CloseOutcome.hidToTray].
  Future<CloseOutcome> handleWindowClose({required bool windowVisible}) {
    if (_shuttingDown)
      return Future<CloseOutcome>.value(CloseOutcome.shuttingDown);
    if (windowVisible)
      return Future<CloseOutcome>.value(CloseOutcome.hidToTray);
    return requestExit();
  }

  /// The shutdown every path shares: the tray's Exit, a close request on a
  /// hidden window, and the `--quit` handshake an installer uses.
  Future<CloseOutcome> requestExit() async {
    if (_shuttingDown) return CloseOutcome.shuttingDown;
    _shuttingDown = true;
    try {
      await effects.resumeSuspendedProcesses();
      await effects.destroyWindows();
    } finally {
      effects.exitApplication();
    }
    return CloseOutcome.shuttingDown;
  }
}
