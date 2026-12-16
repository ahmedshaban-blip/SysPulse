import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';

// ---------------------------------------------------------------------------
// Self-contained Win64 FFI Structs & Bindings (zero win32 package drift)
// ---------------------------------------------------------------------------

final class _Point extends Struct {
  @Int32()
  external int x;

  @Int32()
  external int y;
}

final class _Rect extends Struct {
  @Int32()
  external int left;

  @Int32()
  external int top;

  @Int32()
  external int right;

  @Int32()
  external int bottom;
}

final class _Msg extends Struct {
  @IntPtr()
  external int hwnd;

  @Uint32()
  external int message;

  @IntPtr()
  external int wParam;

  @IntPtr()
  external int lParam;

  @Uint32()
  external int time;

  @Int32()
  external int ptX;

  @Int32()
  external int ptY;
}

final class _PaintStruct extends Struct {
  @IntPtr()
  external int hdc;

  @Int32()
  external int fErase;

  @Int32()
  external int rcLeft;

  @Int32()
  external int rcTop;

  @Int32()
  external int rcRight;

  @Int32()
  external int rcBottom;

  @Int32()
  external int fRestore;

  @Int32()
  external int fIncUpdate;

  @Array(32)
  external Array<Uint8> rgbReserved;
}

typedef _WndProcNative = IntPtr Function(
  IntPtr hwnd,
  Uint32 msg,
  IntPtr wParam,
  IntPtr lParam,
);

final class _WndClassExW extends Struct {
  @Uint32()
  external int cbSize;

  @Uint32()
  external int style;

  external Pointer<NativeFunction<_WndProcNative>> lpfnWndProc;

  @Int32()
  external int cbClsExtra;

  @Int32()
  external int cbWndExtra;

  @IntPtr()
  external int hInstance;

  @IntPtr()
  external int hIcon;

  @IntPtr()
  external int hCursor;

  @IntPtr()
  external int hbrBackground;

  external Pointer<Utf16> lpszMenuName;

  external Pointer<Utf16> lpszClassName;

  @IntPtr()
  external int hIconSm;
}

// Kernel32
typedef _GetModuleHandleWNative = IntPtr Function(Pointer<Utf16> lpModuleName);
typedef _GetModuleHandleWDart = int Function(Pointer<Utf16> lpModuleName);

// User32
typedef _RegisterClassExWNative = Uint16 Function(Pointer<_WndClassExW> lpwcx);
typedef _RegisterClassExWDart = int Function(Pointer<_WndClassExW> lpwcx);

typedef _CreateWindowExWNative = IntPtr Function(
  Uint32 dwExStyle,
  Pointer<Utf16> lpClassName,
  Pointer<Utf16> lpWindowName,
  Uint32 dwStyle,
  Int32 x,
  Int32 y,
  Int32 nWidth,
  Int32 nHeight,
  IntPtr hWndParent,
  IntPtr hMenu,
  IntPtr hInstance,
  Pointer<Void> lpParam,
);
typedef _CreateWindowExWDart = int Function(
  int dwExStyle,
  Pointer<Utf16> lpClassName,
  Pointer<Utf16> lpWindowName,
  int dwStyle,
  int x,
  int y,
  int nWidth,
  int nHeight,
  int hWndParent,
  int hMenu,
  int hInstance,
  Pointer<Void> lpParam,
);

typedef _DefWindowProcWNative = IntPtr Function(
  IntPtr hwnd,
  Uint32 msg,
  IntPtr wParam,
  IntPtr lParam,
);
typedef _DefWindowProcWDart = int Function(
  int hwnd,
  int msg,
  int wParam,
  int lParam,
);

typedef _PeekMessageWNative = Int32 Function(
  Pointer<_Msg> lpMsg,
  IntPtr hWnd,
  Uint32 wMsgFilterMin,
  Uint32 wMsgFilterMax,
  Uint32 wRemoveMsg,
);
typedef _PeekMessageWDart = int Function(
  Pointer<_Msg> lpMsg,
  int hWnd,
  int wMsgFilterMin,
  int wMsgFilterMax,
  int wRemoveMsg,
);

typedef _TranslateMessageNative = Int32 Function(Pointer<_Msg> lpMsg);
typedef _TranslateMessageDart = int Function(Pointer<_Msg> lpMsg);

typedef _DispatchMessageWNative = IntPtr Function(Pointer<_Msg> lpMsg);
typedef _DispatchMessageWDart = int Function(Pointer<_Msg> lpMsg);

typedef _ShowWindowNative = Int32 Function(IntPtr hwnd, Int32 nCmdShow);
typedef _ShowWindowDart = int Function(int hwnd, int nCmdShow);

typedef _UpdateWindowNative = Int32 Function(IntPtr hwnd);
typedef _UpdateWindowDart = int Function(int hwnd);

typedef _DestroyWindowNative = Int32 Function(IntPtr hwnd);
typedef _DestroyWindowDart = int Function(int hwnd);

typedef _SetWindowPosNative = Int32 Function(
  IntPtr hWnd,
  IntPtr hWndInsertAfter,
  Int32 x,
  Int32 y,
  Int32 cx,
  Int32 cy,
  Uint32 uFlags,
);
typedef _SetWindowPosDart = int Function(
  int hWnd,
  int hWndInsertAfter,
  int x,
  int y,
  int cx,
  int cy,
  int uFlags,
);

typedef _SetLayeredWindowAttributesNative = Int32 Function(
  IntPtr hwnd,
  Uint32 crKey,
  Uint8 bAlpha,
  Uint32 dwFlags,
);
typedef _SetLayeredWindowAttributesDart = int Function(
  int hwnd,
  int crKey,
  int bAlpha,
  int dwFlags,
);

typedef _SetWindowRgnNative = Int32 Function(
  IntPtr hWnd,
  IntPtr hRgn,
  Int32 bRedraw,
);
typedef _SetWindowRgnDart = int Function(int hWnd, int hRgn, int bRedraw);

typedef _InvalidateRectNative = Int32 Function(
  IntPtr hWnd,
  Pointer<_Rect> lpRect,
  Int32 bErase,
);
typedef _InvalidateRectDart = int Function(
  int hWnd,
  Pointer<_Rect> lpRect,
  int bErase,
);

typedef _BeginPaintNative = IntPtr Function(
  IntPtr hWnd,
  Pointer<_PaintStruct> lpPaint,
);
typedef _BeginPaintDart = int Function(
  int hWnd,
  Pointer<_PaintStruct> lpPaint,
);

typedef _EndPaintNative = Int32 Function(
  IntPtr hWnd,
  Pointer<_PaintStruct> lpPaint,
);
typedef _EndPaintDart = int Function(int hWnd, Pointer<_PaintStruct> lpPaint);

typedef _GetClientRectNative = Int32 Function(
  IntPtr hWnd,
  Pointer<_Rect> lpRect,
);
typedef _GetClientRectDart = int Function(int hWnd, Pointer<_Rect> lpRect);

typedef _ScreenToClientNative = Int32 Function(
  IntPtr hWnd,
  Pointer<_Point> lpPoint,
);
typedef _ScreenToClientDart = int Function(int hWnd, Pointer<_Point> lpPoint);

typedef _FillRectNative = Int32 Function(
  IntPtr hDC,
  Pointer<_Rect> lprc,
  IntPtr hbr,
);
typedef _FillRectDart = int Function(int hDC, Pointer<_Rect> lprc, int hbr);

typedef _DrawTextWNative = Int32 Function(
  IntPtr hdc,
  Pointer<Utf16> lpchText,
  Int32 cchText,
  Pointer<_Rect> lprc,
  Uint32 format,
);
typedef _DrawTextWDart = int Function(
  int hdc,
  Pointer<Utf16> lpchText,
  int cchText,
  Pointer<_Rect> lprc,
  int format,
);

typedef _LoadCursorWNative = IntPtr Function(
  IntPtr hInstance,
  IntPtr lpCursorName,
);
typedef _LoadCursorWDart = int Function(int hInstance, int lpCursorName);

typedef _GetSystemMetricsNative = Int32 Function(Int32 nIndex);
typedef _GetSystemMetricsDart = int Function(int nIndex);

// Gdi32
typedef _CreateCompatibleDCNative = IntPtr Function(IntPtr hdc);
typedef _CreateCompatibleDCDart = int Function(int hdc);

typedef _CreateCompatibleBitmapNative = IntPtr Function(
  IntPtr hdc,
  Int32 cx,
  Int32 cy,
);
typedef _CreateCompatibleBitmapDart = int Function(int hdc, int cx, int cy);

typedef _SelectObjectNative = IntPtr Function(IntPtr hdc, IntPtr h);
typedef _SelectObjectDart = int Function(int hdc, int h);

typedef _DeleteObjectNative = Int32 Function(IntPtr ho);
typedef _DeleteObjectDart = int Function(int ho);

typedef _DeleteDCNative = Int32 Function(IntPtr hdc);
typedef _DeleteDCDart = int Function(int hdc);

typedef _BitBltNative = Int32 Function(
  IntPtr hdc,
  Int32 x,
  Int32 y,
  Int32 cx,
  Int32 cy,
  IntPtr hdcSrc,
  Int32 x1,
  Int32 y1,
  Uint32 rop,
);
typedef _BitBltDart = int Function(
  int hdc,
  int x,
  int y,
  int cx,
  int cy,
  int hdcSrc,
  int x1,
  int y1,
  int rop,
);

typedef _CreateSolidBrushNative = IntPtr Function(Uint32 color);
typedef _CreateSolidBrushDart = int Function(int color);

typedef _CreatePenNative = IntPtr Function(
  Int32 iStyle,
  Int32 cWidth,
  Uint32 color,
);
typedef _CreatePenDart = int Function(int iStyle, int cWidth, int color);

typedef _RoundRectNative = Int32 Function(
  IntPtr hdc,
  Int32 left,
  Int32 top,
  Int32 right,
  Int32 bottom,
  Int32 width,
  Int32 height,
);
typedef _RoundRectDart = int Function(
  int hdc,
  int left,
  int top,
  int right,
  int bottom,
  int width,
  int height,
);

typedef _CreateRoundRectRgnNative = IntPtr Function(
  Int32 x1,
  Int32 y1,
  Int32 x2,
  Int32 y2,
  Int32 w,
  Int32 h,
);
typedef _CreateRoundRectRgnDart = int Function(
  int x1,
  int y1,
  int x2,
  int y2,
  int w,
  int h,
);

typedef _SetBkModeNative = Int32 Function(IntPtr hdc, Int32 mode);
typedef _SetBkModeDart = int Function(int hdc, int mode);

typedef _SetTextColorNative = Uint32 Function(IntPtr hdc, Uint32 color);
typedef _SetTextColorDart = int Function(int hdc, int color);

typedef _CreateFontWNative = IntPtr Function(
  Int32 cHeight,
  Int32 cWidth,
  Int32 cEscapement,
  Int32 cOrientation,
  Int32 cWeight,
  Uint32 bItalic,
  Uint32 bUnderline,
  Uint32 bStrikeOut,
  Uint32 iCharSet,
  Uint32 iOutPrecision,
  Uint32 iClipPrecision,
  Uint32 iQuality,
  Uint32 iPitchAndFamily,
  Pointer<Utf16> pszFaceName,
);
typedef _CreateFontWDart = int Function(
  int cHeight,
  int cWidth,
  int cEscapement,
  int cOrientation,
  int cWeight,
  int bItalic,
  int bUnderline,
  int bStrikeOut,
  int iCharSet,
  int iOutPrecision,
  int iClipPrecision,
  int iQuality,
  int iPitchAndFamily,
  Pointer<Utf16> pszFaceName,
);

/// Pure Native Win32 Always-on-Top Floating Screen Widget (`WS_POPUP` +
/// `WS_EX_TOPMOST` + `WS_EX_TOOLWINDOW` + `WS_EX_LAYERED`).
///
/// Runs inside a dedicated lightweight Dart Isolate with its own Win32 message
/// pump and double-buffered GDI renderer:
/// - Zero dependency on `desktop_multi_window` (never disappears or crashes).
/// - Uses < 1 MB RAM instead of spawning an extra 80 MB Flutter engine.
/// - Styled strictly with Quvlox Core Telemetry (Palette 01) tokens.
class NativeFloatingOverlayController {
  NativeFloatingOverlayController({
    required this.onPurgeRam,
    required this.onRestoreDashboard,
    required this.onClosed,
  });

  final Future<double> Function() onPurgeRam;
  final VoidCallback onRestoreDashboard;
  final VoidCallback onClosed;

  Isolate? _isolate;
  ReceivePort? _mainReceivePort;
  SendPort? _overlaySendPort;
  bool _isOpen = false;

  bool get isOpen => _isOpen;

  Future<void> open({
    required bool isDarkMode,
    required Map<String, dynamic> initialTelemetry,
  }) async {
    if (!Platform.isWindows || _isOpen) return;

    _isOpen = true;
    _mainReceivePort = ReceivePort();
    final readyCompleter = Completer<SendPort>();

    _mainReceivePort!.listen((dynamic message) async {
      if (message is SendPort) {
        _overlaySendPort = message;
        if (!readyCompleter.isCompleted) {
          readyCompleter.complete(message);
        }
        return;
      }

      if (message is Map<String, dynamic>) {
        final type = message['action'] as String?;
        if (type == 'purge_ram') {
          final freedMb = await onPurgeRam();
          _overlaySendPort?.send(<String, dynamic>{
            'type': 'toast',
            'text': freedMb > 0
                ? '+${freedMb.toStringAsFixed(0)} MB freed'
                : 'Standby trimmed',
          });
        } else if (type == 'open_dashboard') {
          onRestoreDashboard();
        } else if (type == 'closed') {
          await close();
        }
      }
    });

    _isolate = await Isolate.spawn(
      _overlayIsolateEntry,
      <String, dynamic>{
        'mainSendPort': _mainReceivePort!.sendPort,
        'isDarkMode': isDarkMode,
        'telemetry': initialTelemetry,
      },
      debugName: 'SysPulseNativeOverlay',
    );

    await readyCompleter.future.timeout(
      const Duration(seconds: 3),
      onTimeout: () => _mainReceivePort!.sendPort,
    );
  }

  void updateTelemetry(Map<String, dynamic> telemetry) {
    if (!_isOpen || _overlaySendPort == null) return;
    _overlaySendPort!.send(<String, dynamic>{
      'type': 'telemetry',
      'data': telemetry,
    });
  }

  void updateTheme({required bool isDarkMode}) {
    if (!_isOpen || _overlaySendPort == null) return;
    _overlaySendPort!.send(<String, dynamic>{
      'type': 'theme',
      'isDarkMode': isDarkMode,
    });
  }

  Future<void> close() async {
    if (!_isOpen) return;
    _isOpen = false;
    _overlaySendPort?.send(<String, dynamic>{'type': 'close'});
    _overlaySendPort = null;

    await Future<void>.delayed(const Duration(milliseconds: 60));
    _mainReceivePort?.close();
    _mainReceivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    onClosed();
  }
}

typedef VoidCallback = void Function();

// ---------------------------------------------------------------------------
// Isolate-local Win32 Native Overlay Implementation
// ---------------------------------------------------------------------------

class _OverlayPalette {
  const _OverlayPalette({
    required this.surface,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.textPrimary,
    required this.textSecondary,
    required this.success,
    required this.successSubtle,
  });

  final int surface;
  final int surfaceSubtle;
  final int borderSubtle;
  final int primary;
  final int onPrimary;
  final int accent;
  final int textPrimary;
  final int textSecondary;
  final int success;
  final int successSubtle;

  // Quvlox Core Telemetry (Palette 01) — Dark & Light
  static const _OverlayPalette dark = _OverlayPalette(
    surface: 0x0F1E26,
    surfaceSubtle: 0x142630,
    borderSubtle: 0x1E3540,
    primary: 0x16A37F,
    onPrimary: 0x081217,
    accent: 0xF07156,
    textPrimary: 0xF1F5F9,
    textSecondary: 0x94A3B8,
    success: 0x22C55E,
    successSubtle: 0x143326,
  );

  static const _OverlayPalette light = _OverlayPalette(
    surface: 0xE6F4F1,
    surfaceSubtle: 0xFFFFFF,
    borderSubtle: 0xD1E5E0,
    primary: 0x0F4C5C,
    onPrimary: 0xFFFFFF,
    accent: 0xE85D3F,
    textPrimary: 0x0F172A,
    textSecondary: 0x475569,
    success: 0x15803D,
    successSubtle: 0xDCFCE7,
  );
}

class _Win32Api {
  _Win32Api() {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final user32 = DynamicLibrary.open('user32.dll');
    final gdi32 = DynamicLibrary.open('gdi32.dll');

    getModuleHandleW = kernel32.lookupFunction<_GetModuleHandleWNative,
        _GetModuleHandleWDart>('GetModuleHandleW');

    registerClassExW = user32.lookupFunction<_RegisterClassExWNative,
        _RegisterClassExWDart>('RegisterClassExW');
    createWindowExW = user32.lookupFunction<_CreateWindowExWNative,
        _CreateWindowExWDart>('CreateWindowExW');
    defWindowProcW = user32
        .lookupFunction<_DefWindowProcWNative, _DefWindowProcWDart>(
            'DefWindowProcW');
    peekMessageW =
        user32.lookupFunction<_PeekMessageWNative, _PeekMessageWDart>(
            'PeekMessageW');
    translateMessage = user32.lookupFunction<_TranslateMessageNative,
        _TranslateMessageDart>('TranslateMessage');
    dispatchMessageW = user32.lookupFunction<_DispatchMessageWNative,
        _DispatchMessageWDart>('DispatchMessageW');
    showWindow =
        user32.lookupFunction<_ShowWindowNative, _ShowWindowDart>('ShowWindow');
    updateWindow = user32
        .lookupFunction<_UpdateWindowNative, _UpdateWindowDart>('UpdateWindow');
    destroyWindow = user32.lookupFunction<_DestroyWindowNative,
        _DestroyWindowDart>('DestroyWindow');
    setWindowPos = user32
        .lookupFunction<_SetWindowPosNative, _SetWindowPosDart>('SetWindowPos');
    setLayeredWindowAttributes = user32.lookupFunction<
        _SetLayeredWindowAttributesNative,
        _SetLayeredWindowAttributesDart>('SetLayeredWindowAttributes');
    setWindowRgn = user32
        .lookupFunction<_SetWindowRgnNative, _SetWindowRgnDart>('SetWindowRgn');
    invalidateRect = user32.lookupFunction<_InvalidateRectNative,
        _InvalidateRectDart>('InvalidateRect');
    beginPaint =
        user32.lookupFunction<_BeginPaintNative, _BeginPaintDart>('BeginPaint');
    endPaint =
        user32.lookupFunction<_EndPaintNative, _EndPaintDart>('EndPaint');
    getClientRect = user32.lookupFunction<_GetClientRectNative,
        _GetClientRectDart>('GetClientRect');
    screenToClient = user32.lookupFunction<_ScreenToClientNative,
        _ScreenToClientDart>('ScreenToClient');
    fillRect =
        user32.lookupFunction<_FillRectNative, _FillRectDart>('FillRect');
    drawTextW =
        user32.lookupFunction<_DrawTextWNative, _DrawTextWDart>('DrawTextW');
    loadCursorW = user32
        .lookupFunction<_LoadCursorWNative, _LoadCursorWDart>('LoadCursorW');
    getSystemMetrics = user32.lookupFunction<_GetSystemMetricsNative,
        _GetSystemMetricsDart>('GetSystemMetrics');

    createCompatibleDC = gdi32.lookupFunction<_CreateCompatibleDCNative,
        _CreateCompatibleDCDart>('CreateCompatibleDC');
    createCompatibleBitmap = gdi32.lookupFunction<_CreateCompatibleBitmapNative,
        _CreateCompatibleBitmapDart>('CreateCompatibleBitmap');
    selectObject = gdi32
        .lookupFunction<_SelectObjectNative, _SelectObjectDart>('SelectObject');
    deleteObject = gdi32
        .lookupFunction<_DeleteObjectNative, _DeleteObjectDart>('DeleteObject');
    deleteDC =
        gdi32.lookupFunction<_DeleteDCNative, _DeleteDCDart>('DeleteDC');
    bitBlt = gdi32.lookupFunction<_BitBltNative, _BitBltDart>('BitBlt');
    createSolidBrush = gdi32.lookupFunction<_CreateSolidBrushNative,
        _CreateSolidBrushDart>('CreateSolidBrush');
    createPen =
        gdi32.lookupFunction<_CreatePenNative, _CreatePenDart>('CreatePen');
    roundRect =
        gdi32.lookupFunction<_RoundRectNative, _RoundRectDart>('RoundRect');
    createRoundRectRgn = gdi32.lookupFunction<_CreateRoundRectRgnNative,
        _CreateRoundRectRgnDart>('CreateRoundRectRgn');
    setBkMode =
        gdi32.lookupFunction<_SetBkModeNative, _SetBkModeDart>('SetBkMode');
    setTextColor = gdi32
        .lookupFunction<_SetTextColorNative, _SetTextColorDart>('SetTextColor');
    createFontW = gdi32
        .lookupFunction<_CreateFontWNative, _CreateFontWDart>('CreateFontW');
  }

  late final _GetModuleHandleWDart getModuleHandleW;
  late final _RegisterClassExWDart registerClassExW;
  late final _CreateWindowExWDart createWindowExW;
  late final _DefWindowProcWDart defWindowProcW;
  late final _PeekMessageWDart peekMessageW;
  late final _TranslateMessageDart translateMessage;
  late final _DispatchMessageWDart dispatchMessageW;
  late final _ShowWindowDart showWindow;
  late final _UpdateWindowDart updateWindow;
  late final _DestroyWindowDart destroyWindow;
  late final _SetWindowPosDart setWindowPos;
  late final _SetLayeredWindowAttributesDart setLayeredWindowAttributes;
  late final _SetWindowRgnDart setWindowRgn;
  late final _InvalidateRectDart invalidateRect;
  late final _BeginPaintDart beginPaint;
  late final _EndPaintDart endPaint;
  late final _GetClientRectDart getClientRect;
  late final _ScreenToClientDart screenToClient;
  late final _FillRectDart fillRect;
  late final _DrawTextWDart drawTextW;
  late final _LoadCursorWDart loadCursorW;
  late final _GetSystemMetricsDart getSystemMetrics;

  late final _CreateCompatibleDCDart createCompatibleDC;
  late final _CreateCompatibleBitmapDart createCompatibleBitmap;
  late final _SelectObjectDart selectObject;
  late final _DeleteObjectDart deleteObject;
  late final _DeleteDCDart deleteDC;
  late final _BitBltDart bitBlt;
  late final _CreateSolidBrushDart createSolidBrush;
  late final _CreatePenDart createPen;
  late final _RoundRectDart roundRect;
  late final _CreateRoundRectRgnDart createRoundRectRgn;
  late final _SetBkModeDart setBkMode;
  late final _SetTextColorDart setTextColor;
  late final _CreateFontWDart createFontW;
}

class _OverlayRuntime {
  _OverlayRuntime({
    required this.api,
    required this.mainSendPort,
    required this.isDarkMode,
    required this.telemetry,
  });

  static const int compactW = 248;
  static const int compactH = 70;
  static const int expandedW = 264;
  static const int expandedH = 176;

  static const int wmPaint = 0x000F;
  static const int wmEraseBkgnd = 0x0014;
  static const int wmNcHitTest = 0x0084;
  static const int wmNcLButtonDblClk = 0x00A3;
  static const int wmLButtonUp = 0x0202;
  static const int wmLButtonDblClk = 0x0203;
  static const int wmRButtonUp = 0x0205;
  static const int wmDestroy = 0x0002;

  static const int htClient = 1;
  static const int htCaption = 2;

  static const int hwndTopmost = -1;
  static const int swpNoSize = 0x0001;
  static const int swpNoMove = 0x0002;
  static const int swpNoActivate = 0x0010;
  static const int swpShowWindow = 0x0040;

  final _Win32Api api;
  final SendPort mainSendPort;

  bool isDarkMode;
  Map<String, dynamic> telemetry;
  bool isExpanded = false;
  bool isPurging = false;
  String? toastMessage;
  Timer? toastClearTimer;
  int hwnd = 0;

  int get width => isExpanded ? expandedW : compactW;
  int get height => isExpanded ? expandedH : compactH;

  // Hit-test rectangles in client coordinates
  bool _inBoostBtn(int x, int y) =>
      x >= width - 66 && x <= width - 32 && y >= 15 && y <= 55;

  bool _inExpandBtn(int x, int y) =>
      x >= width - 28 && x <= width - 6 && y >= 15 && y <= 55;

  static int _colorRef(int hexRgb) {
    final r = (hexRgb >> 16) & 0xFF;
    final g = (hexRgb >> 8) & 0xFF;
    final b = hexRgb & 0xFF;
    return (b << 16) | (g << 8) | r;
  }

  int handleWndProc(int hWnd, int msg, int wParam, int lParam) {
    switch (msg) {
      case wmEraseBkgnd:
        return 1; // Double-buffered in WM_PAINT

      case wmNcHitTest:
        final sx = _signedLoWord(lParam);
        final sy = _signedHiWord(lParam);
        final pt = calloc<_Point>();
        try {
          pt.ref.x = sx;
          pt.ref.y = sy;
          api.screenToClient(hWnd, pt);
          final cx = pt.ref.x;
          final cy = pt.ref.y;
          if (_inBoostBtn(cx, cy) || _inExpandBtn(cx, cy)) {
            return htClient;
          }
          return htCaption; // Native smooth dragging anywhere else
        } finally {
          calloc.free(pt);
        }

      case wmLButtonUp:
        final cx = _signedLoWord(lParam);
        final cy = _signedHiWord(lParam);
        if (_inBoostBtn(cx, cy)) {
          if (!isPurging) {
            isPurging = true;
            toastMessage = 'Purging...';
            api.invalidateRect(hWnd, nullptr, 0);
            mainSendPort.send(<String, dynamic>{'action': 'purge_ram'});
          }
          return 0;
        }
        if (_inExpandBtn(cx, cy)) {
          _toggleExpanded();
          return 0;
        }
        return 0;

      case wmLButtonDblClk:
      case wmNcLButtonDblClk:
        mainSendPort.send(<String, dynamic>{'action': 'open_dashboard'});
        return 0;

      case wmRButtonUp:
        mainSendPort.send(<String, dynamic>{'action': 'open_dashboard'});
        return 0;

      case wmPaint:
        _paint(hWnd);
        return 0;

      case wmDestroy:
        mainSendPort.send(<String, dynamic>{'action': 'closed'});
        return 0;

      default:
        return api.defWindowProcW(hWnd, msg, wParam, lParam);
    }
  }

  void _toggleExpanded() {
    isExpanded = !isExpanded;
    if (hwnd == 0) return;
    api.setWindowPos(
      hwnd,
      hwndTopmost,
      0,
      0,
      width,
      height,
      swpNoMove | swpNoActivate | swpShowWindow,
    );
    final rgn = api.createRoundRectRgn(0, 0, width + 1, height + 1, 20, 20);
    api.setWindowRgn(hwnd, rgn, 1);
    api.invalidateRect(hwnd, nullptr, 0);
  }

  void showToast(String text) {
    isPurging = false;
    toastMessage = text;
    if (hwnd != 0) {
      api.invalidateRect(hwnd, nullptr, 0);
    }
    toastClearTimer?.cancel();
    toastClearTimer = Timer(const Duration(milliseconds: 2400), () {
      toastMessage = null;
      if (hwnd != 0) {
        api.invalidateRect(hwnd, nullptr, 0);
      }
    });
  }

  void keepTopmost() {
    if (hwnd == 0) return;
    api.setWindowPos(
      hwnd,
      hwndTopmost,
      0,
      0,
      0,
      0,
      swpNoMove | swpNoSize | swpNoActivate | swpShowWindow,
    );
  }

  void _paint(int hWnd) {
    final ps = calloc<_PaintStruct>();
    final rc = calloc<_Rect>();

    try {
      final hdc = api.beginPaint(hWnd, ps);
      api.getClientRect(hWnd, rc);
      final w = rc.ref.right - rc.ref.left;
      final h = rc.ref.bottom - rc.ref.top;

      final memDc = api.createCompatibleDC(hdc);
      final memBmp = api.createCompatibleBitmap(hdc, w, h);
      final oldBmp = api.selectObject(memDc, memBmp);

      try {
        _drawContent(memDc, w, h);
        api.bitBlt(hdc, 0, 0, w, h, memDc, 0, 0, 0x00CC0020); // SRCCOPY
      } finally {
        api.selectObject(memDc, oldBmp);
        api.deleteObject(memBmp);
        api.deleteDC(memDc);
        api.endPaint(hWnd, ps);
      }
    } finally {
      calloc.free(ps);
      calloc.free(rc);
    }
  }

  void _drawContent(int dc, int w, int h) {
    final pal = isDarkMode ? _OverlayPalette.dark : _OverlayPalette.light;
    final cpu = (telemetry['cpuPercent'] as num?)?.toDouble() ?? 0.0;
    final ram = (telemetry['ramPercent'] as num?)?.toDouble() ?? 0.0;
    final cFree = (telemetry['cFreeGb'] as num?)?.toDouble() ?? 0.0;
    final topApps = (telemetry['topApps'] as List<dynamic>?) ?? <dynamic>[];

    // Background + 1px hairline border
    _drawRoundBox(
      dc,
      0,
      0,
      w,
      h,
      18,
      fillHex: pal.surface,
      borderHex: pal.borderSubtle,
    );

    final monoBold = _createFont('Consolas', 13, 700);
    final monoSmall = _createFont('Consolas', 11, 600);
    final uiFont = _createFont('Segoe UI', 12, 600);
    final iconFont = _createFont('Segoe UI', 15, 700);

    try {
      api.setBkMode(dc, 1); // TRANSPARENT

      // Left metrics area (or toast banner)
      final leftEnd = w - 74;
      if (toastMessage != null) {
        _drawRoundBox(
          dc,
          12,
          18,
          leftEnd,
          52,
          10,
          fillHex: pal.successSubtle,
          borderHex: pal.success,
        );
        _drawText(
          dc,
          toastMessage!,
          16,
          18,
          leftEnd - 4,
          52,
          monoBold,
          pal.success,
          0x25, // DT_CENTER | DT_VCENTER | DT_SINGLELINE
        );
      } else {
        _drawStatRow(
          dc,
          label: 'RAM',
          percent: ram,
          topY: 16,
          rightX: leftEnd,
          font: monoBold,
          pal: pal,
        );
        _drawStatRow(
          dc,
          label: 'CPU',
          percent: cpu,
          topY: 40,
          rightX: leftEnd,
          font: monoBold,
          pal: pal,
        );
      }

      // Boost / Purge RAM button
      final btnLeft = w - 66;
      final btnRight = w - 32;
      _drawRoundBox(
        dc,
        btnLeft,
        17,
        btnRight,
        53,
        10,
        fillHex: isPurging ? pal.surfaceSubtle : pal.primary,
        borderHex: pal.primary,
      );
      _drawText(
        dc,
        '⚡',
        btnLeft,
        17,
        btnRight,
        53,
        iconFont,
        isPurging ? pal.primary : pal.onPrimary,
        0x25,
      );

      // Expand / Collapse chevron button
      _drawText(
        dc,
        isExpanded ? '▲' : '▼',
        w - 28,
        17,
        w - 6,
        53,
        monoSmall,
        pal.textSecondary,
        0x25,
      );

      // Expanded details panel (264x176)
      if (isExpanded) {
        _fillBox(dc, 12, 70, w - 12, 71, pal.borderSubtle);
        _drawText(
          dc,
          'C: FREE ${cFree.toStringAsFixed(1)} GB',
          12,
          78,
          w - 92,
          96,
          monoSmall,
          pal.textSecondary,
          0x20, // DT_SINGLELINE
        );
        _drawText(
          dc,
          '2x: Open',
          w - 90,
          78,
          w - 12,
          96,
          monoSmall,
          pal.primary,
          0x22, // DT_RIGHT | DT_SINGLELINE
        );

        int rowY = 102;
        for (final raw in topApps.take(2)) {
          final item = raw as Map<String, dynamic>;
          final name = (item['displayName'] as String? ?? '');
          final mb = (item['ramMb'] as num?)?.toDouble() ?? 0.0;

          _drawRoundBox(
            dc,
            12,
            rowY,
            w - 12,
            rowY + 26,
            8,
            fillHex: pal.surfaceSubtle,
            borderHex: pal.borderSubtle,
          );
          _drawText(
            dc,
            name,
            20,
            rowY,
            w - 78,
            rowY + 26,
            uiFont,
            pal.textPrimary,
            0x00008024, // DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS
          );
          _drawText(
            dc,
            '${mb.toStringAsFixed(0)} MB',
            w - 76,
            rowY,
            w - 18,
            rowY + 26,
            monoSmall,
            pal.textSecondary,
            0x26, // DT_RIGHT | DT_VCENTER | DT_SINGLELINE
          );
          rowY += 32;
        }
      }
    } finally {
      api.deleteObject(monoBold);
      api.deleteObject(monoSmall);
      api.deleteObject(uiFont);
      api.deleteObject(iconFont);
    }
  }

  void _drawStatRow(
    int dc, {
    required String label,
    required double percent,
    required int topY,
    required int rightX,
    required int font,
    required _OverlayPalette pal,
  }) {
    final clamped = percent.clamp(0.0, 100.0);
    final barColor = clamped > 80 ? pal.accent : pal.primary;

    _drawText(
      dc,
      label,
      12,
      topY - 2,
      44,
      topY + 16,
      font,
      pal.textSecondary,
      0x24, // DT_VCENTER | DT_SINGLELINE
    );

    final trackLeft = 46;
    final trackRight = rightX - 38;
    final trackTop = topY + 4;
    final trackBottom = topY + 11;

    _drawRoundBox(
      dc,
      trackLeft,
      trackTop,
      trackRight,
      trackBottom,
      4,
      fillHex: pal.surfaceSubtle,
      borderHex: pal.borderSubtle,
    );

    final fillWidth = ((trackRight - trackLeft) * (clamped / 100.0)).round();
    if (fillWidth > 2) {
      _drawRoundBox(
        dc,
        trackLeft,
        trackTop,
        trackLeft + fillWidth,
        trackBottom,
        4,
        fillHex: barColor,
        borderHex: barColor,
      );
    }

    _drawText(
      dc,
      '${clamped.toStringAsFixed(0)}%',
      rightX - 36,
      topY - 2,
      rightX,
      topY + 16,
      font,
      pal.textPrimary,
      0x26, // DT_RIGHT | DT_VCENTER | DT_SINGLELINE
    );
  }

  void _drawRoundBox(
    int dc,
    int l,
    int t,
    int r,
    int b,
    int radius, {
    required int fillHex,
    required int borderHex,
  }) {
    final brush = api.createSolidBrush(_colorRef(fillHex));
    final pen = api.createPen(0, 1, _colorRef(borderHex));
    final oldBrush = api.selectObject(dc, brush);
    final oldPen = api.selectObject(dc, pen);
    try {
      api.roundRect(dc, l, t, r, b, radius, radius);
    } finally {
      api.selectObject(dc, oldBrush);
      api.selectObject(dc, oldPen);
      api.deleteObject(brush);
      api.deleteObject(pen);
    }
  }

  void _fillBox(int dc, int l, int t, int r, int b, int fillHex) {
    final brush = api.createSolidBrush(_colorRef(fillHex));
    final rect = calloc<_Rect>();
    try {
      rect.ref.left = l;
      rect.ref.top = t;
      rect.ref.right = r;
      rect.ref.bottom = b;
      api.fillRect(dc, rect, brush);
    } finally {
      calloc.free(rect);
      api.deleteObject(brush);
    }
  }

  void _drawText(
    int dc,
    String text,
    int l,
    int t,
    int r,
    int b,
    int font,
    int colorHex,
    int flags,
  ) {
    final oldFont = api.selectObject(dc, font);
    api.setTextColor(dc, _colorRef(colorHex));
    final textPtr = text.toNativeUtf16();
    final rect = calloc<_Rect>();
    try {
      rect.ref.left = l;
      rect.ref.top = t;
      rect.ref.right = r;
      rect.ref.bottom = b;
      api.drawTextW(dc, textPtr, -1, rect, flags);
    } finally {
      api.selectObject(dc, oldFont);
      calloc.free(textPtr);
      calloc.free(rect);
    }
  }

  int _createFont(String family, int heightPx, int weight) {
    final facePtr = family.toNativeUtf16();
    try {
      return api.createFontW(
        -heightPx,
        0,
        0,
        0,
        weight,
        0,
        0,
        0,
        1, // DEFAULT_CHARSET
        0,
        0,
        5, // CLEARTYPE_QUALITY
        0,
        facePtr,
      );
    } finally {
      calloc.free(facePtr);
    }
  }

  static int _signedLoWord(int lParam) {
    final v = lParam & 0xFFFF;
    return v >= 0x8000 ? v - 0x10000 : v;
  }

  static int _signedHiWord(int lParam) {
    final v = (lParam >> 16) & 0xFFFF;
    return v >= 0x8000 ? v - 0x10000 : v;
  }
}

void _overlayIsolateEntry(Map<String, dynamic> initArgs) {
  final mainSendPort = initArgs['mainSendPort'] as SendPort;
  final isDarkMode = initArgs['isDarkMode'] as bool? ?? true;
  final telemetry =
      (initArgs['telemetry'] as Map<String, dynamic>?) ?? <String, dynamic>{};

  final api = _Win32Api();
  final runtime = _OverlayRuntime(
    api: api,
    mainSendPort: mainSendPort,
    isDarkMode: isDarkMode,
    telemetry: Map<String, dynamic>.of(telemetry),
  );

  final wndProcCallable = NativeCallable<_WndProcNative>.isolateLocal(
    runtime.handleWndProc,
    exceptionalReturn: 0,
  );

  final hInstance = api.getModuleHandleW(nullptr);
  final className = 'SysPulseQuvloxHud_${DateTime.now().microsecondsSinceEpoch}';
  final classNamePtr = className.toNativeUtf16();
  final windowTitlePtr = 'SysPulse Overlay'.toNativeUtf16();

  final wc = calloc<_WndClassExW>();
  wc.ref.cbSize = sizeOf<_WndClassExW>();
  wc.ref.style = 0x0001 | 0x0002 | 0x0008; // CS_HREDRAW | CS_VREDRAW | CS_DBLCLKS
  wc.ref.lpfnWndProc = wndProcCallable.nativeFunction;
  wc.ref.hInstance = hInstance;
  wc.ref.hCursor = api.loadCursorW(0, 32512); // IDC_ARROW
  wc.ref.lpszClassName = classNamePtr;

  api.registerClassExW(wc);
  calloc.free(wc);

  final screenW = api.getSystemMetrics(0); // SM_CXSCREEN
  final startX = (screenW - _OverlayRuntime.compactW - 28).clamp(24, screenW);
  const startY = 28;

  // WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_LAYERED | WS_EX_NOACTIVATE
  const exStyle = 0x00000008 | 0x00000080 | 0x00080000 | 0x08000000;
  // WS_POPUP | WS_VISIBLE
  const style = 0x80000000 | 0x10000000;

  final hwnd = api.createWindowExW(
    exStyle,
    classNamePtr,
    windowTitlePtr,
    style,
    startX,
    startY,
    _OverlayRuntime.compactW,
    _OverlayRuntime.compactH,
    0,
    0,
    hInstance,
    nullptr,
  );

  calloc.free(classNamePtr);
  calloc.free(windowTitlePtr);

  if (hwnd == 0) {
    wndProcCallable.close();
    mainSendPort.send(<String, dynamic>{'action': 'closed'});
    return;
  }

  runtime.hwnd = hwnd;

  // 95% semi-transparent layered surface + rounded pill region
  api.setLayeredWindowAttributes(hwnd, 0, 242, 0x00000002); // LWA_ALPHA
  final rgn = api.createRoundRectRgn(
    0,
    0,
    _OverlayRuntime.compactW + 1,
    _OverlayRuntime.compactH + 1,
    20,
    20,
  );
  api.setWindowRgn(hwnd, rgn, 1);
  api.showWindow(hwnd, 4); // SW_SHOWNOACTIVATE
  api.updateWindow(hwnd);

  final isolateReceivePort = ReceivePort();
  mainSendPort.send(isolateReceivePort.sendPort);

  final msg = calloc<_Msg>();
  Timer? pumpTimer;
  Timer? topmostTimer;

  void shutdown() {
    pumpTimer?.cancel();
    topmostTimer?.cancel();
    runtime.toastClearTimer?.cancel();
    if (runtime.hwnd != 0) {
      final h = runtime.hwnd;
      runtime.hwnd = 0;
      api.destroyWindow(h);
    }
    calloc.free(msg);
    wndProcCallable.close();
    isolateReceivePort.close();
  }

  // Pump Win32 message queue at 60Hz while keeping Dart ReceivePort responsive
  pumpTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
    if (runtime.hwnd == 0) return;
    while (api.peekMessageW(msg, 0, 0, 0, 0x0001) != 0) {
      api.translateMessage(msg);
      api.dispatchMessageW(msg);
    }
  });

  // Periodically reinforce HWND_TOPMOST without stealing focus
  topmostTimer = Timer.periodic(const Duration(seconds: 3), (_) {
    runtime.keepTopmost();
  });

  isolateReceivePort.listen((dynamic incoming) {
    if (incoming is! Map<String, dynamic>) return;
    final type = incoming['type'] as String?;
    switch (type) {
      case 'telemetry':
        runtime.telemetry =
            Map<String, dynamic>.of(incoming['data'] as Map<String, dynamic>);
        if (runtime.hwnd != 0) {
          api.invalidateRect(runtime.hwnd, nullptr, 0);
        }
      case 'theme':
        runtime.isDarkMode = incoming['isDarkMode'] as bool? ?? true;
        if (runtime.hwnd != 0) {
          api.invalidateRect(runtime.hwnd, nullptr, 0);
        }
      case 'toast':
        runtime.showToast(incoming['text'] as String? ?? 'Done');
      case 'close':
        shutdown();
    }
  });
}
