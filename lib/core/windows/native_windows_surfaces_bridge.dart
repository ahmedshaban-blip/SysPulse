import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Lock-free Win32 IPC bridge between Dart Cubits and the native C++ Win32
/// surfaces hosted on the main UI thread inside `windows/runner/main.cpp`:
/// - Mode B: System Tray Quick-Action Popup (`QuvloxSysPulseTrayPopup`)
/// - Mode C: Always-on-Top Floating Screen Widget (`QuvloxSysPulseOverlayHUD`)
///
/// Uses `SetWindowTextW` + `PostMessageW(WM_APP + N)` — completely eliminating
/// `WM_COPYDATA` struct-alignment / cross-thread `SendMessage` failures.
class NativeWindowsSurfacesBridge {
  static const String _mailboxClass = 'QuvloxSysPulseMailboxClass';
  static const String _mailboxTitle = 'QuvloxSysPulseMailbox';
  static const String _telemetryBufTitle = 'QuvloxSysPulseTelemetryBuf';
  static const String _toastBufTitle = 'QuvloxSysPulseToastBuf';
  static const String _stringsBufTitle = 'QuvloxSysPulseStringsBuf';

  static const int _wmApp = 0x8000;
  static const int _msgUpdateTelemetry = _wmApp + 1;
  static const int _msgShowOverlay = _wmApp + 2;
  static const int _msgHideOverlay = _wmApp + 3;
  static const int _msgShowToast = _wmApp + 4;
  static const int _msgToggleTrayPopup = _wmApp + 5;
  static const int _msgHideTrayPopup = _wmApp + 6;
  static const int _msgRestoreMain = _wmApp + 7;
  static const int _msgHideMain = _wmApp + 8;
  static const int _msgClearMailbox = _wmApp + 9;
  static const int _msgSetWidgetMetric = _wmApp + 10;
  static const int _msgSetStrings = _wmApp + 11;
  static const int _msgSetWidgetLayerMode = _wmApp + 12;
  static const int _msgSetNetworkMetricMode = _wmApp + 13;
  static const int _msgSetNetworkSpeedVisibility = _wmApp + 14;

  Timer? _actionPollTimer;
  int _cachedMailboxHwnd = 0;
  int _cachedTelemetryHwnd = 0;
  int _cachedToastHwnd = 0;
  int _cachedStringsHwnd = 0;

  void Function()? onPurgeRam;
  void Function()? onOpenDashboard;
  void Function()? onOverlayHidden;
  void Function(String executableName, List<int> pids)? onKillProcess;

  int _findWindow(String? className, String title) {
    if (!Platform.isWindows) return 0;
    final classPtr = className != null ? className.toNativeUtf16() : nullptr;
    final titlePtr = title.toNativeUtf16();
    try {
      return FindWindow(classPtr, titlePtr);
    } finally {
      if (classPtr != nullptr) calloc.free(classPtr);
      calloc.free(titlePtr);
    }
  }

  int _mailboxHwnd() {
    if (_cachedMailboxHwnd != 0 && IsWindow(_cachedMailboxHwnd) != 0) {
      return _cachedMailboxHwnd;
    }
    _cachedMailboxHwnd = _findWindow(_mailboxClass, _mailboxTitle);
    return _cachedMailboxHwnd;
  }

  int _telemetryHwnd() {
    if (_cachedTelemetryHwnd != 0 && IsWindow(_cachedTelemetryHwnd) != 0) {
      return _cachedTelemetryHwnd;
    }
    _cachedTelemetryHwnd = _findWindow('STATIC', _telemetryBufTitle);
    return _cachedTelemetryHwnd;
  }

  int _stringsHwnd() {
    if (_cachedStringsHwnd != 0 && IsWindow(_cachedStringsHwnd) != 0) {
      return _cachedStringsHwnd;
    }
    _cachedStringsHwnd = _findWindow('STATIC', _stringsBufTitle);
    return _cachedStringsHwnd;
  }

  int _toastHwnd() {
    if (_cachedToastHwnd != 0 && IsWindow(_cachedToastHwnd) != 0) {
      return _cachedToastHwnd;
    }
    _cachedToastHwnd = _findWindow('STATIC', _toastBufTitle);
    return _cachedToastHwnd;
  }

  void _post(int msg) {
    if (!Platform.isWindows) return;
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;
    PostMessage(hwnd, msg, 0, 0);
  }

  /// The words the native tray popup and floating widget draw, one per line,
  /// in the order `main.cpp` reads them. Called at startup and whenever the
  /// language changes.
  void pushNativeStrings(List<String> values) {
    if (!Platform.isWindows) return;
    final int hwnd = _stringsHwnd();
    if (hwnd == 0) return;
    _writeBufferText(hwnd, values.join('\n'));
    _post(_msgSetStrings);
  }

  /// 0 above every window, 1 on the desktop only. Takes effect immediately.
  void setWidgetLayerMode(int mode) {
    if (!Platform.isWindows) return;
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;
    PostMessage(hwnd, _msgSetWidgetLayerMode, mode, 0);
  }

  /// 0 download, 1 upload, 2 both. Both native surfaces redraw on the next
  /// paint.
  void setNetworkMetricMode(int mode) {
    if (!Platform.isWindows) return;
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;
    PostMessage(hwnd, _msgSetNetworkMetricMode, mode, 0);
  }

  /// Whether the speed line is drawn while the widget is compact (wparam) and
  /// while it is open (lparam). Both surfaces resize on the next paint.
  void setNetworkSpeedVisibility({
    required bool compact,
    required bool expanded,
  }) {
    if (!Platform.isWindows) return;
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;
    PostMessage(
      hwnd,
      _msgSetNetworkSpeedVisibility,
      compact ? 1 : 0,
      expanded ? 1 : 0,
    );
  }

  /// 0 CPU, 1 memory, 2 both. The overlay redraws on the next paint.
  void setWidgetMetric(int metric) {
    if (!Platform.isWindows) return;
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;
    PostMessage(hwnd, _msgSetWidgetMetric, metric, 0);
  }

  void _writeBufferText(int targetHwnd, String text) {
    if (!Platform.isWindows || targetHwnd == 0) return;
    final ptr = text.toNativeUtf16();
    try {
      SetWindowText(targetHwnd, ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  void startListening() {
    if (!Platform.isWindows) return;
    _actionPollTimer?.cancel();
    _actionPollTimer = Timer.periodic(
      const Duration(milliseconds: 120),
      (_) => _pollMailboxActions(),
    );
  }

  void _pollMailboxActions() {
    final hwnd = _mailboxHwnd();
    if (hwnd == 0) return;

    final len = GetWindowTextLength(hwnd);
    if (len <= 0) return;

    final buf = wsalloc(len + 1);
    try {
      final copied = GetWindowText(hwnd, buf, len + 1);
      if (copied <= 0) return;
      final raw = buf.toDartString();
      _post(_msgClearMailbox);

      for (final line in raw.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        if (trimmed == 'PURGE_RAM') {
          onPurgeRam?.call();
        } else if (trimmed == 'OPEN_DASHBOARD') {
          onOpenDashboard?.call();
        } else if (trimmed == 'OVERLAY_HIDDEN') {
          onOverlayHidden?.call();
        } else if (trimmed.startsWith('KILL\t')) {
          final parts = trimmed.split('\t');
          if (parts.length >= 3) {
            final exe = parts[1];
            final pids = parts[2]
                .split(',')
                .map((e) => int.tryParse(e.trim()))
                .whereType<int>()
                .toList();
            onKillProcess?.call(exe, pids);
          }
        }
      }
    } finally {
      free(buf);
    }
  }

  void updateTelemetry({
    required bool isDarkMode,
    required Map<String, dynamic> telemetry,
  }) {
    final cpu = (telemetry['cpuPercent'] as num?)?.toDouble() ?? 0.0;
    final ram = (telemetry['ramPercent'] as num?)?.toDouble() ?? 0.0;
    final ramUsed = (telemetry['ramUsedGb'] as num?)?.toDouble() ?? 0.0;
    final ramTotal = (telemetry['ramTotalGb'] as num?)?.toDouble() ?? 0.0;
    final cFree = (telemetry['cFreeGb'] as num?)?.toDouble() ?? 0.0;
    final netDown = (telemetry['netDownBps'] as num?)?.toDouble() ?? 0.0;
    final netUp = (telemetry['netUpBps'] as num?)?.toDouble() ?? 0.0;
    final topApps = (telemetry['topApps'] as List<dynamic>?) ?? <dynamic>[];

    final sb = StringBuffer()
      ..write(isDarkMode ? '1' : '0')
      ..write('\t')
      ..write(cpu.toStringAsFixed(1))
      ..write('\t')
      ..write(ram.toStringAsFixed(1))
      ..write('\t')
      ..write(ramUsed.toStringAsFixed(1))
      ..write('\t')
      ..write(ramTotal.toStringAsFixed(1))
      ..write('\t')
      ..write(cFree.toStringAsFixed(1))
      ..write('\t')
      ..write(netDown.toStringAsFixed(0))
      ..write('\t')
      ..write(netUp.toStringAsFixed(0));

    for (final raw in topApps.take(4)) {
      final item = raw as Map<String, dynamic>;
      final display =
          (item['displayName'] as String? ?? '').replaceAll('\t', ' ');
      final exe =
          (item['executableName'] as String? ?? '').replaceAll('\t', ' ');
      final ramMb = (item['ramMb'] as num?)?.toDouble() ?? 0.0;
      final count = (item['instanceCount'] as num?)?.toInt() ?? 1;
      final pids =
          (item['pids'] as List<dynamic>?)?.cast<int>() ?? const <int>[];

      sb
        ..write('\n')
        ..write(display)
        ..write('\t')
        ..write(exe)
        ..write('\t')
        ..write(ramMb.toStringAsFixed(1))
        ..write('\t')
        ..write(count)
        ..write('\t')
        ..write(pids.join(','));
    }

    _writeBufferText(_telemetryHwnd(), sb.toString());
    _post(_msgUpdateTelemetry);
  }

  void showOverlay() => _post(_msgShowOverlay);

  void hideOverlay() => _post(_msgHideOverlay);

  void showOverlayToast(String message) {
    _writeBufferText(_toastHwnd(), message);
    _post(_msgShowToast);
  }

  void toggleTrayPopup() => _post(_msgToggleTrayPopup);

  void hideTrayPopup() => _post(_msgHideTrayPopup);

  void hideMainWindowNative() => _post(_msgHideMain);

  void restoreMainWindowNative() => _post(_msgRestoreMain);

  void dispose() {
    _actionPollTimer?.cancel();
  }
}
