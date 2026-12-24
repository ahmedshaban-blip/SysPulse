import 'dart:io';

/// Asks a running SysPulse to close itself, the way an installer has to.
///
/// The request is sent twice: the first close on a visible window hides it to
/// the tray, and the second one, arriving while it is hidden, quits for real.
/// That is why the grace period exists rather than a single shot.
class RunningInstanceQuit {
  const RunningInstanceQuit._();

  /// Sends WM_CLOSE to every other SysPulse window, waits, then sends it again.
  /// Returns nothing: whether the app obeyed is not something this process can
  /// prove, and the caller exits either way.
  static Future<void> requestShutdown({
    Duration grace = const Duration(milliseconds: 900),
  }) async {
    if (!Platform.isWindows) return;
    await _postClose();
    await Future<void>.delayed(grace);
    await _postClose();
  }

  /// PowerShell is already the app's way of talking to Windows, and
  /// CloseMainWindow is the documented WM_CLOSE sender. Our own process is
  /// excluded so the quit helper cannot close itself before it finishes.
  static Future<void> _postClose() async {
    const String script =
        r'Get-Process -Name syspulse -ErrorAction SilentlyContinue | '
        r'Where-Object { $_.Id -ne $PID } | '
        r'ForEach-Object { $_.CloseMainWindow() | Out-Null }';
    try {
      await Process.run(
        'powershell',
        <String>[
          '-NoProfile',
          '-NonInteractive',
          '-WindowStyle',
          'Hidden',
          '-Command',
          script,
        ],
      ).timeout(const Duration(seconds: 8));
    } catch (_) {
      // Nothing to close, or no PowerShell: the caller still exits.
    }
  }
}
