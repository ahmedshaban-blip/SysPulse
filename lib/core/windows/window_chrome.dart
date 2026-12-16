import 'dart:ffi';
import 'dart:io';
import 'dart:math' as math;

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

// WS_MAXIMIZE has no exported constant in win32 6.4.
const int _wsMaximize = 0x01000000;
// SWP_NOMOVE is not exported either.
const int _swpNoMove = 0x0002;

/// Owns the Win32 side of the main window: a dark caption while we still have
/// one, then a frameless client area so the app draws its own title bar.
///
/// Everything here is best effort. If a call fails the window keeps its normal
/// caption and the UI hides the custom title bar, so a Win32 quirk can never
/// leave the user with a window they cannot move or close.
class WindowChrome {
  const WindowChrome._();

  static HWND? _handle;
  static bool frameless = false;

  static HWND? get handle => _handle;

  static void attach() {
    final HWND? found = _findOwnWindow();
    if (found == null) return;
    _handle = found;
    _applyDarkCaption(found);
    _fitWindow(found);

    final int style = GetWindowLongPtr(found, GWL_STYLE).value;
    final int next = style & ~WS_CAPTION;
    if (next == style) return;
    final Win32Result<int> written = SetWindowLongPtr(found, GWL_STYLE, next);
    if (written.error.isError) return;
    final int flags = SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED | _swpNoMove;
    SetWindowPos(found, null, 0, 0, 0, 0, SET_WINDOW_POS_FLAGS(flags));
    frameless = true;
  }

  /// Physical pixels, so the caller scales by the device pixel ratio.
  static void moveBy(double dx, double dy) {
    final HWND? h = _handle;
    if (h == null) return;
    if (dx == 0 && dy == 0) return;
    final Pointer<RECT> rect = calloc<RECT>();
    try {
      if (!GetWindowRect(h, rect).value) return;
      final int flags = SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE;
      SetWindowPos(
        h,
        null,
        rect.ref.left + dx.round(),
        rect.ref.top + dy.round(),
        0,
        0,
        SET_WINDOW_POS_FLAGS(flags),
      );
    } finally {
      free(rect);
    }
  }

  static void minimize() {
    final HWND? h = _handle;
    if (h != null) ShowWindow(h, SW_MINIMIZE);
  }

  static void toggleMaximize() {
    final HWND? h = _handle;
    if (h == null) return;
    final int style = GetWindowLongPtr(h, GWL_STYLE).value;
    ShowWindow(h, (style & _wsMaximize) != 0 ? SW_RESTORE : SW_MAXIMIZE);
  }

  static void close() => exit(0);

  /// Gives the window a sensible size at the current DPI and centres it. The
  /// runner template starts at 1280x720 at 10,10, which is smaller than the
  /// layout wants on a high DPI screen.
  static void _fitWindow(HWND h) {
    try {
      final DynamicLibrary user32 = DynamicLibrary.open('user32.dll');
      final int Function(int) metrics =
          user32.lookupFunction<Int32 Function(Int32), int Function(int)>('GetSystemMetrics');
      final int Function(int) dpiForWindow =
          user32.lookupFunction<Uint32 Function(IntPtr), int Function(int)>('GetDpiForWindow');

      final int dpi = dpiForWindow(h.address);
      final double scale = (dpi <= 0 ? 96 : dpi) / 96.0;
      final int screenW = metrics(0); // SM_CXSCREEN
      final int screenH = metrics(1); // SM_CYSCREEN
      if (screenW <= 0 || screenH <= 0) return;

      final int targetW = math.min((1440 * scale).round(), screenW - 80);
      final int targetH = math.min((900 * scale).round(), screenH - 80);
      final int x = ((screenW - targetW) / 2).round();
      final int y = ((screenH - targetH) / 2).round();
      final int flags = SWP_NOZORDER | SWP_NOACTIVATE;
      SetWindowPos(h, null, x, y, targetW, targetH, SET_WINDOW_POS_FLAGS(flags));
    } catch (_) {
      // Leave the runner's default geometry alone.
    }
  }

  static void _applyDarkCaption(HWND h) {
    final Pointer<Int32> flag = calloc<Int32>();
    try {
      flag.value = 1;
      DwmSetWindowAttribute(h, DWMWA_USE_IMMERSIVE_DARK_MODE, flag.cast(), sizeOf<Int32>());
    } catch (_) {
      // Older Windows builds reject the attribute; the caption stays light and
      // that is all that changes.
    } finally {
      free(flag);
    }
  }

  static HWND? _findOwnWindow() {
    _found = null;
    _foundArea = 0;
    final Pointer<NativeFunction<WNDENUMPROC>> callback =
        Pointer.fromFunction<WNDENUMPROC>(_ownWindowCallback, 1);
    EnumWindows(callback, const LPARAM(0));
    return _found;
  }
}

HWND? _found;
int _foundArea = 0;

int _ownWindowCallback(Pointer window, int lParam) {
  final HWND h = HWND(window);
  if (!IsWindowVisible(h)) return 1;
  final Pointer<Uint32> pid = calloc<Uint32>();
  final Pointer<RECT> rect = calloc<RECT>();
  try {
    GetWindowThreadProcessId(h, pid);
    if (pid.value != GetCurrentProcessId()) return 1;
    if (!GetWindowRect(h, rect).value) return 1;
    final int width = rect.ref.right - rect.ref.left;
    final int height = rect.ref.bottom - rect.ref.top;
    final int area = width * height;
    if (area > _foundArea) {
      _foundArea = area;
      _found = h;
    }
  } finally {
    free(pid);
    free(rect);
  }
  return 1;
}
