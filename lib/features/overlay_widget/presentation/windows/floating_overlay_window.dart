import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/sub_window_win32_helper.dart';

/// Mode C — Floating Screen Widget (Always-on-Top Overlay).
/// - Uses direct Win32 `HWND_TOPMOST` + `WS_EX_TOOLWINDOW` APIs so it never
///   disappears or conflicts with `window_manager` in the main window.
/// - Compact pill mode (`220x64`) expandable to (`240x160`)
/// - Draggable from anywhere on the pill (`beginNativeDrag`)
/// - Live RAM % & CPU % micro-bars
/// - One-click `[Boost/Clean RAM]` button with instant freed-MB feedback toast
/// - Double-click gesture to restore the Main Dashboard
class FloatingOverlayWindowApp extends StatefulWidget {
  const FloatingOverlayWindowApp({
    super.key,
    required this.windowId,
    required this.initialDarkMode,
    required this.initialTelemetry,
  });

  final int windowId;
  final bool initialDarkMode;
  final Map<String, dynamic> initialTelemetry;

  @override
  State<FloatingOverlayWindowApp> createState() =>
      _FloatingOverlayWindowAppState();
}

class _FloatingOverlayWindowAppState extends State<FloatingOverlayWindowApp> {
  static const String _windowTitle = 'SysPulse Overlay';

  late Map<String, dynamic> _telemetry;
  bool _isExpanded = false;
  bool _isBoosting = false;
  String? _freedToast;
  int _hwnd = 0;
  Timer? _topmostKeepAliveTimer;

  @override
  void initState() {
    super.initState();
    _telemetry = Map<String, dynamic>.of(widget.initialTelemetry);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _attachWin32Overlay();
    });

    DesktopMultiWindow.setMethodHandler((
      MethodCall call,
      int fromWindowId,
    ) async {
      if (call.method == 'telemetry_update' && call.arguments is String) {
        final decoded =
            jsonDecode(call.arguments as String) as Map<String, dynamic>;
        final prevFreed = (_telemetry['lastFreedMb'] as num?)?.toDouble() ?? 0;
        final nextFreed = (decoded['lastFreedMb'] as num?)?.toDouble() ?? 0;
        if (mounted) {
          setState(() {
            _telemetry = decoded;
            if (_isBoosting && nextFreed > 0 && nextFreed != prevFreed) {
              _isBoosting = false;
              _freedToast = '+${nextFreed.toStringAsFixed(0)} MB freed';
            }
          });
        }
      }
      return null;
    });
  }

  void _attachWin32Overlay() {
    if (!Platform.isWindows) return;
    _hwnd = SubWindowWin32Helper.configureFramelessTopmost(
      windowTitle: _windowTitle,
      width: 220,
      height: 64,
      x: 48,
      y: 48,
    );

    _topmostKeepAliveTimer?.cancel();
    _topmostKeepAliveTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) {
        if (_hwnd == 0) {
          _hwnd = SubWindowWin32Helper.configureFramelessTopmost(
            windowTitle: _windowTitle,
            width: _isExpanded ? 240 : 220,
            height: _isExpanded ? 160 : 64,
          );
        } else {
          SubWindowWin32Helper.keepTopmost(_hwnd);
        }
      },
    );
  }

  void _toggleExpanded() {
    final next = !_isExpanded;
    setState(() => _isExpanded = next);
    if (Platform.isWindows) {
      if (_hwnd == 0) {
        _hwnd = SubWindowWin32Helper.findWindowByTitle(_windowTitle);
      }
      SubWindowWin32Helper.resizeTopmost(
        _hwnd,
        next ? 240 : 220,
        next ? 160 : 64,
      );
    }
  }

  Future<void> _triggerRamBoost() async {
    setState(() {
      _isBoosting = true;
      _freedToast = 'Purging...';
    });
    await MultiWindowIpcService.sendToMainWindow('purge_ram');
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) {
      final freed = (_telemetry['lastFreedMb'] as num?)?.toDouble() ?? 0.0;
      setState(() {
        _isBoosting = false;
        _freedToast = freed > 0
            ? '+${freed.toStringAsFixed(0)} MB freed'
            : 'Standby trimmed';
      });
      await Future<void>.delayed(const Duration(seconds: 2));
      if (mounted) {
        setState(() => _freedToast = null);
      }
    }
  }

  @override
  void dispose() {
    _topmostKeepAliveTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: widget.initialDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _FloatingPillSurface(
        telemetry: _telemetry,
        isExpanded: _isExpanded,
        isBoosting: _isBoosting,
        freedToast: _freedToast,
        onStartDrag: () {
          if (_hwnd == 0) {
            _hwnd = SubWindowWin32Helper.findWindowByTitle(_windowTitle);
          }
          SubWindowWin32Helper.beginNativeDrag(_hwnd);
        },
        onToggleExpanded: _toggleExpanded,
        onBoostRam: _triggerRamBoost,
        onDoubleTapRestore: () =>
            MultiWindowIpcService.sendToMainWindow('open_dashboard'),
      ),
    );
  }
}

class _FloatingPillSurface extends StatelessWidget {
  const _FloatingPillSurface({
    required this.telemetry,
    required this.isExpanded,
    required this.isBoosting,
    required this.freedToast,
    required this.onStartDrag,
    required this.onToggleExpanded,
    required this.onBoostRam,
    required this.onDoubleTapRestore,
  });

  final Map<String, dynamic> telemetry;
  final bool isExpanded;
  final bool isBoosting;
  final String? freedToast;
  final VoidCallback onStartDrag;
  final VoidCallback onToggleExpanded;
  final VoidCallback onBoostRam;
  final VoidCallback onDoubleTapRestore;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final cpu = (telemetry['cpuPercent'] as num?)?.toDouble() ?? 0.0;
    final ram = (telemetry['ramPercent'] as num?)?.toDouble() ?? 0.0;
    final cFree = (telemetry['cFreeGb'] as num?)?.toDouble() ?? 0.0;
    final topApps = (telemetry['topApps'] as List<dynamic>?) ?? <dynamic>[];

    return Scaffold(
      backgroundColor: tokens.background,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => onStartDrag(),
        onDoubleTap: onDoubleTapRestore,
        child: Container(
          decoration: BoxDecoration(
            color: tokens.surface,
            border: Border.all(color: tokens.borderSubtle, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Row(
                children: <Widget>[
                  // Live RAM & CPU Micro-bars
                  Expanded(
                    child: freedToast != null
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.successSubtle,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              freedToast!,
                              style: AppTheme.mono(
                                context,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: tokens.success,
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              _MicroStatBar(
                                label: 'RAM',
                                percent: ram,
                                color:
                                    ram > 80 ? tokens.accent : tokens.primary,
                              ),
                              const SizedBox(height: 6),
                              _MicroStatBar(
                                label: 'CPU',
                                percent: cpu,
                                color:
                                    cpu > 80 ? tokens.accent : tokens.primary,
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(width: 8),
                  // One-click Boost/Clean RAM button
                  Tooltip(
                    message: 'Boost / Clean RAM Now',
                    child: InkWell(
                      onTap: isBoosting ? null : onBoostRam,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: tokens.primary,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.rocket_launch_rounded,
                          size: 16,
                          color: tokens.onPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Expand/Collapse toggle
                  InkWell(
                    onTap: onToggleExpanded,
                    borderRadius: BorderRadius.circular(6),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        isExpanded
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 16,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              if (isExpanded) ...<Widget>[
                const SizedBox(height: 8),
                Divider(height: 1, color: tokens.borderSubtle),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Text(
                      'C: FREE ${cFree.toStringAsFixed(1)} GB',
                      style: AppTheme.mono(
                        context,
                        fontSize: 10,
                        color: tokens.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '2x Click: Open',
                      style: AppTheme.mono(
                        context,
                        fontSize: 9,
                        color: tokens.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ...topApps.take(2).map((raw) {
                  final item = raw as Map<String, dynamic>;
                  final name = item['displayName'] as String? ?? '';
                  final mb = (item['ramMb'] as num?)?.toDouble() ?? 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        Text(
                          '${mb.toStringAsFixed(0)} MB',
                          style: AppTheme.mono(
                            context,
                            fontSize: 10,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MicroStatBar extends StatelessWidget {
  const _MicroStatBar({
    required this.label,
    required this.percent,
    required this.color,
  });

  final String label;
  final double percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Row(
      children: <Widget>[
        SizedBox(
          width: 30,
          child: Text(
            label,
            style: AppTheme.mono(
              context,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: tokens.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: tokens.surfaceSubtle,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 32,
          child: Text(
            '${percent.toStringAsFixed(0)}%',
            textAlign: TextAlign.right,
            style: AppTheme.mono(
              context,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
