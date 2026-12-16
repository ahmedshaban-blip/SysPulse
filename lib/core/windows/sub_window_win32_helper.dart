import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Pure Win32 window manager for secondary `desktop_multi_window` surfaces
/// (`floating_overlay` & `tray_popup`).
///
/// Avoids mixing `window_manager` plugin hooks into secondary engines (which
/// can cause Windows to collapse or hide sub-windows after a few seconds).
class SubWindowWin32Helper {
  const SubWindowWin32Helper._();

  static const int _gwlStyle = -16;
  static const int _gwlExStyle = -20;
  static const int _wsPopup = 0x80000000;
  static const int _wsVisible = 0x10000000;
  static const int _wsClipSiblings = 0x04000000;
  static const int _wsClipChildren = 0x02000000;
  static const int _wsExTopmost = 0x00000008;
  static const int _wsExToolWindow = 0x00000080;

  static const int _hwndTopmost = -1;
  static const int _swpNoSize = 0x0001;
  static const int _swpNoMove = 0x0002;
  static const int _swpNoActivate = 0x0010;
  static const int _swpShowWindow = 0x0040;
  static const int _swpFrameChanged = 0x0020;

  static const int _wmNcLButtonDown = 0x00A1;
  static const int _htCaption = 2;

  static int findWindowByTitle(String windowTitle) {
    if (!Platform.isWindows) return 0;
    final titlePtr = windowTitle.toNativeUtf16();
    try {
      return FindWindow(nullptr, titlePtr);
    } finally {
      calloc.free(titlePtr);
    }
  }

  /// Configures a borderless, always-on-top tool window that stays visible
  /// above all desktop applications without cluttering the Windows taskbar.
  static int configureFramelessTopmost({
    required String windowTitle,
    required int width,
    required int height,
    int? x,
    int? y,
  }) {
    if (!Platform.isWindows) return 0;
    final hwnd = findWindowByTitle(windowTitle);
    if (hwnd == 0) return 0;

    SetWindowLongPtr(
      hwnd,
      _gwlStyle,
      _wsPopup | _wsVisible | _wsClipSiblings | _wsClipChildren,
    );

    final exStyle = GetWindowLongPtr(hwnd, _gwlExStyle);
    SetWindowLongPtr(
      hwnd,
      _gwlExStyle,
      exStyle | _wsExTopmost | _wsExToolWindow,
    );

    final flags = _swpFrameChanged |
        _swpShowWindow |
        (x == null || y == null ? _swpNoMove : 0);

    SetWindowPos(
      hwnd,
      _hwndTopmost,
      x ?? 0,
      y ?? 0,
      width,
      height,
      flags,
    );

    ShowWindow(hwnd, SW_SHOWNOACTIVATE);
    return hwnd;
  }

  /// Re-asserts `HWND_TOPMOST` without stealing focus or moving the widget.
  static void keepTopmost(int hwnd) {
    if (!Platform.isWindows || hwnd == 0) return;
    if (IsWindow(hwnd) == 0) return;
    if (IsWindowVisible(hwnd) == 0) {
      ShowWindow(hwnd, SW_SHOWNOACTIVATE);
    }
    SetWindowPos(
      hwnd,
      _hwndTopmost,
      0,
      0,
      0,
      0,
      _swpNoMove | _swpNoSize | _swpNoActivate | _swpShowWindow,
    );
  }

  /// Resizes the frameless sub-window while keeping its top-left position.
  static void resizeTopmost(int hwnd, int width, int height) {
    if (!Platform.isWindows || hwnd == 0) return;
    SetWindowPos(
      hwnd,
      _hwndTopmost,
      0,
      0,
      width,
      height,
      _swpNoMove | _swpNoActivate | _swpShowWindow,
    );
  }

  /// Initiates smooth native Win32 caption dragging from any pointer-down event.
  static void beginNativeDrag(int hwnd) {
    if (!Platform.isWindows || hwnd == 0) return;
    ReleaseCapture();
    PostMessage(hwnd, _wmNcLButtonDown, _htCaption, 0);
  }

  /// Returns true if the given HWND is currently the foreground focused window.
  static bool isForeground(int hwnd) {
    if (!Platform.isWindows || hwnd == 0) return false;
    return GetForegroundWindow() == hwnd;
  }

  /// Computes bottom-right coordinates anchored near the Windows taskbar clock.
  static ({int x, int y, int screenW, int screenH}) getTrayAnchorCoords({
    required int popupWidth,
    required int popupHeight,
  }) {
    if (!Platform.isWindows) {
      return (x: 1000, y: 400, screenW: 1920, screenH: 1080);
    }
    final screenW = GetSystemMetrics(0); // SM_CXSCREEN
    final screenH = GetSystemMetrics(1); // SM_CYSCREEN
    final x = (screenW - popupWidth - 16).clamp(16, screenW);
    final y = (screenH - popupHeight - 56).clamp(16, screenH);
    return (x: x, y: y, screenW: screenW, screenH: screenH);
  }
}
