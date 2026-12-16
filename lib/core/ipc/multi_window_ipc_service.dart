import 'dart:convert';
import 'dart:io';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/services.dart';

/// Synchronizes live telemetry snapshots and cross-window actions across:
/// - Window 0: Main Full Dashboard
/// - Native Win32 Floating Screen Widget (`onTelemetryUpdated`)
/// - Sub-window `tray_popup`: System Tray Quick-Action Popup (360x480)
class MultiWindowIpcService {
  final Set<int> _registeredSubWindowIds = <int>{};
  Map<String, dynamic> _latestTelemetry = <String, dynamic>{};

  void Function()? onPurgeRamRequested;
  void Function(String executableName, List<int> pids)? onKillProcessRequested;
  void Function()? onOpenDashboardRequested;
  void Function()? onToggleOverlayRequested;
  void Function()? onTrayPopupClosed;
  void Function(Map<String, dynamic> payload)? onTelemetryUpdated;

  Map<String, dynamic> get latestTelemetry => _latestTelemetry;

  void registerSubWindow(int windowId) {
    _registeredSubWindowIds.add(windowId);
  }

  void unregisterSubWindow(int windowId) {
    _registeredSubWindowIds.remove(windowId);
  }

  /// Initializes the main window's method handler to receive commands
  /// dispatched from the System Tray Popup.
  void initializeMainWindowHandler() {
    if (!Platform.isWindows) return;
    DesktopMultiWindow.setMethodHandler((
      MethodCall call,
      int fromWindowId,
    ) async {
      switch (call.method) {
        case 'request_telemetry':
          return jsonEncode(_latestTelemetry);
        case 'purge_ram':
          onPurgeRamRequested?.call();
          return true;
        case 'kill_process':
          final args = jsonDecode(call.arguments as String)
              as Map<String, dynamic>;
          final exe = args['executableName'] as String;
          final pids = (args['pids'] as List<dynamic>).cast<int>();
          onKillProcessRequested?.call(exe, pids);
          return true;
        case 'open_dashboard':
          onOpenDashboardRequested?.call();
          return true;
        case 'toggle_overlay':
          onToggleOverlayRequested?.call();
          return true;
        case 'tray_popup_closed':
          onTrayPopupClosed?.call();
          return true;
        default:
          return null;
      }
    });
  }

  /// Broadcasts the latest telemetry payload from the Main Dashboard to
  /// the native Floating Screen Widget and active sub-windows.
  Future<void> broadcastTelemetry(Map<String, dynamic> payload) async {
    _latestTelemetry = payload;
    onTelemetryUpdated?.call(payload);

    if (!Platform.isWindows || _registeredSubWindowIds.isEmpty) return;

    final encoded = jsonEncode(payload);
    final staleIds = <int>[];

    for (final windowId in _registeredSubWindowIds) {
      try {
        await DesktopMultiWindow.invokeMethod(
          windowId,
          'telemetry_update',
          encoded,
        );
      } catch (_) {
        staleIds.add(windowId);
      }
    }

    _registeredSubWindowIds.removeAll(staleIds);
  }

  /// Helper used by sub-windows to invoke an action on the Main Window (ID 0).
  static Future<dynamic> sendToMainWindow(
    String method, [
    Map<String, dynamic>? payload,
  ]) async {
    if (!Platform.isWindows) return null;
    return DesktopMultiWindow.invokeMethod(
      0,
      method,
      payload == null ? '' : jsonEncode(payload),
    );
  }
}
