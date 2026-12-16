import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

final class _CopyDataStruct extends Struct {
  @IntPtr()
  external int dwData;

  @Uint32()
  external int cbData;

  external Pointer<Void> lpData;
}

/// Bridges Dart state & Cubits directly to the native Win32 C++ UI surfaces
/// hosted on the main Win32 UI thread inside `windows/runner/main.cpp`:
/// - Mode B: System Tray Quick-Action Popup (`QuvloxSysPulseTrayPopup`)
/// - Mode C: Always-on-Top Floating Screen Widget (`QuvloxSysPulseOverlayHUD`)
///
/// Uses synchronous `WM_COPYDATA` for Dart -> C++ updates and polls the hidden
/// `QuvloxSysPulseMailbox` window text for C++ -> Dart user click events.
class NativeWindowsSurfacesBridge {
  static const String _mailboxClass = 'QuvloxSysPulseMailboxClass';
  static const String _mailboxTitle = 'QuvloxSysPulseMailbox';

  static const int _wmCopyData = 0x004A;
  static const int _cmdUpdateTelemetry = 1;
  static const int _cmdShowOverlay = 2;
  static const int _cmdHideOverlay = 3;
  static const int _cmdShowToast = 4;
  static const int _cmdToggleTrayPopup = 5;
  static const int _cmdHideTrayPopup = 6;
  static const int _cmdRestoreMain = 7;
  static const int _cmdClearMailbox = 8;

  Timer? _actionPollTimer;

  void Function()? onPurgeRam;
  void Function()? onOpenDashboard;
  void Function()? onOverlayHidden;
  void Function(String executableName, List<int> pids)? onKillProcess;

  int _findMailboxHwnd() {
    if (!Platform.isWindows) return 0;
    final classPtr = _mailboxClass.toNativeUtf16();
    final titlePtr = _mailboxTitle.toNativeUtf16();
    try {
      return FindWindow(classPtr, titlePtr);
    } finally {
      calloc.free(classPtr);
      calloc.free(titlePtr);
    }
  }

  void _sendCommand(int commandId, [String payload = '']) {
    if (!Platform.isWindows) return;
    final hwnd = _findMailboxHwnd();
    if (hwnd == 0) return;

    final bytes = utf8.encode(payload);
    final dataPtr = bytes.isNotEmpty ? calloc<Uint8>(bytes.length) : nullptr;
    final cds = calloc<_CopyDataStruct>();

    try {
      if (bytes.isNotEmpty) {
        dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      }
      cds.ref.dwData = commandId;
      cds.ref.cbData = bytes.length;
      cds.ref.lpData = dataPtr.cast<Void>();

      SendMessage(hwnd, _wmCopyData, 0, cds.address);
    } finally {
      calloc.free(cds);
      if (dataPtr != nullptr) {
        calloc.free(dataPtr);
      }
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
    final hwnd = _findMailboxHwnd();
    if (hwnd == 0) return;

    final len = GetWindowTextLength(hwnd);
    if (len <= 0) return;

    final buf = wsalloc(len + 1);
    try {
      final copied = GetWindowText(hwnd, buf, len + 1);
      if (copied <= 0) return;
      final raw = buf.toDartString();
      _sendCommand(_cmdClearMailbox);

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
      ..write(cFree.toStringAsFixed(1));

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

    _sendCommand(_cmdUpdateTelemetry, sb.toString());
  }

  void showOverlay() => _sendCommand(_cmdShowOverlay);

  void hideOverlay() => _sendCommand(_cmdHideOverlay);

  void showOverlayToast(String message) => _sendCommand(_cmdShowToast, message);

  void toggleTrayPopup() => _sendCommand(_cmdToggleTrayPopup);

  void hideTrayPopup() => _sendCommand(_cmdHideTrayPopup);

  void restoreMainWindowNative() => _sendCommand(_cmdRestoreMain);

  void dispose() {
    _actionPollTimer?.cancel();
  }
}
