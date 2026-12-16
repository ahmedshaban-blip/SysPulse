/// Synchronizes live telemetry snapshots and cross-surface actions across:
/// - Main Full Dashboard (Flutter)
/// - Native Win32 System Tray Quick-Action Popup (`360x480`)
/// - Native Win32 Always-on-Top Floating Screen Widget (`252x72` / `268x186`)
class MultiWindowIpcService {
  Map<String, dynamic> _latestTelemetry = <String, dynamic>{};

  void Function()? onPurgeRamRequested;
  void Function(String executableName, List<int> pids)? onKillProcessRequested;
  void Function()? onOpenDashboardRequested;
  void Function()? onToggleOverlayRequested;
  void Function(Map<String, dynamic> payload)? onTelemetryUpdated;

  Map<String, dynamic> get latestTelemetry => _latestTelemetry;

  void initializeMainWindowHandler() {
    // Wired synchronously in OverlayCubit via NativeWindowsSurfacesBridge
  }

  Future<void> broadcastTelemetry(Map<String, dynamic> payload) async {
    _latestTelemetry = payload;
    onTelemetryUpdated?.call(payload);
  }
}
