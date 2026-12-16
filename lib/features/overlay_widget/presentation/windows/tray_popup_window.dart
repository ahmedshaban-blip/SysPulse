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

/// Mode B — System Tray Quick-Action Popup (`360x480`).
/// Borderless, anchored near the bottom-right taskbar clock, auto-closes
/// cleanly when losing foreground focus without interfering with Window 0.
class TrayPopupWindowApp extends StatefulWidget {
  const TrayPopupWindowApp({
    super.key,
    required this.windowId,
    required this.initialDarkMode,
    required this.initialTelemetry,
  });

  final int windowId;
  final bool initialDarkMode;
  final Map<String, dynamic> initialTelemetry;

  @override
  State<TrayPopupWindowApp> createState() => _TrayPopupWindowAppState();
}

class _TrayPopupWindowAppState extends State<TrayPopupWindowApp> {
  static const String _windowTitle = 'SysPulse Quick Telemetry';

  late Map<String, dynamic> _telemetry;
  bool _purging = false;
  int _hwnd = 0;
  Timer? _focusGuardTimer;

  @override
  void initState() {
    super.initState();
    _telemetry = Map<String, dynamic>.of(widget.initialTelemetry);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _configurePopupWindow();
    });

    DesktopMultiWindow.setMethodHandler((
      MethodCall call,
      int fromWindowId,
    ) async {
      if (call.method == 'telemetry_update' && call.arguments is String) {
        final decoded =
            jsonDecode(call.arguments as String) as Map<String, dynamic>;
        if (mounted) {
          setState(() => _telemetry = decoded);
        }
      }
      return null;
    });
  }

  void _configurePopupWindow() {
    if (!Platform.isWindows) return;
    final anchor = SubWindowWin32Helper.getTrayAnchorCoords(
      popupWidth: 360,
      popupHeight: 480,
    );
    _hwnd = SubWindowWin32Helper.configureFramelessTopmost(
      windowTitle: _windowTitle,
      width: 360,
      height: 480,
      x: anchor.x,
      y: anchor.y,
    );

    // Grace period of 800ms before watching for click-outside focus loss
    Future<void>.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      _focusGuardTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) async {
          if (_hwnd != 0 && !SubWindowWin32Helper.isForeground(_hwnd)) {
            _focusGuardTimer?.cancel();
            await MultiWindowIpcService.sendToMainWindow('tray_popup_closed');
            try {
              await WindowController.fromWindowId(widget.windowId).close();
            } catch (_) {}
          }
        },
      );
    });
  }

  @override
  void dispose() {
    _focusGuardTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: widget.initialDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: _TrayPopupBody(
        telemetry: _telemetry,
        isPurging: _purging,
        onPurgeRam: () async {
          setState(() => _purging = true);
          await MultiWindowIpcService.sendToMainWindow('purge_ram');
          await Future<void>.delayed(const Duration(milliseconds: 350));
          if (mounted) setState(() => _purging = false);
        },
        onKillApp: (String exe, List<int> pids) async {
          await MultiWindowIpcService.sendToMainWindow(
            'kill_process',
            <String, dynamic>{
              'executableName': exe,
              'pids': pids,
            },
          );
        },
        onOpenDashboard: () async {
          _focusGuardTimer?.cancel();
          await MultiWindowIpcService.sendToMainWindow('open_dashboard');
          await MultiWindowIpcService.sendToMainWindow('tray_popup_closed');
          try {
            await WindowController.fromWindowId(widget.windowId).close();
          } catch (_) {}
        },
      ),
    );
  }
}

class _TrayPopupBody extends StatelessWidget {
  const _TrayPopupBody({
    required this.telemetry,
    required this.isPurging,
    required this.onPurgeRam,
    required this.onKillApp,
    required this.onOpenDashboard,
  });

  final Map<String, dynamic> telemetry;
  final bool isPurging;
  final VoidCallback onPurgeRam;
  final void Function(String exe, List<int> pids) onKillApp;
  final VoidCallback onOpenDashboard;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final cpu = (telemetry['cpuPercent'] as num?)?.toDouble() ?? 0.0;
    final ram = (telemetry['ramPercent'] as num?)?.toDouble() ?? 0.0;
    final ramUsed = (telemetry['ramUsedGb'] as num?)?.toDouble() ?? 0.0;
    final ramTotal = (telemetry['ramTotalGb'] as num?)?.toDouble() ?? 0.0;
    final topApps = (telemetry['topApps'] as List<dynamic>?) ?? <dynamic>[];

    return Scaffold(
      backgroundColor: tokens.background,
      body: Container(
        decoration: BoxDecoration(
          color: tokens.background,
          border: Border.all(color: tokens.borderSubtle, width: 1),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Header
            Row(
              children: <Widget>[
                Icon(
                  Icons.monitor_heart_outlined,
                  size: 16,
                  color: tokens.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'SysPulse Quick Control',
                  style: AppTheme.display(context, fontSize: 15),
                ),
                const Spacer(),
                Text(
                  'LIVE',
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tokens.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Live RAM & CPU Gauges
            Row(
              children: <Widget>[
                Expanded(
                  child: _MiniGaugeCard(
                    label: 'RAM LOAD',
                    percent: ram,
                    detail:
                        '${ramUsed.toStringAsFixed(1)}/${ramTotal.toStringAsFixed(1)} GB',
                    barColor: ram > 80 ? tokens.accent : tokens.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniGaugeCard(
                    label: 'CPU LOAD',
                    percent: cpu,
                    detail: 'Active Kernel',
                    barColor: cpu > 80 ? tokens.accent : tokens.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'TOP RESOURCE-HEAVY APPS',
              style: AppTheme.mono(
                context,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: topApps.isEmpty
                  ? Center(
                      child: Text(
                        'Waiting for process snapshot...',
                        style: TextStyle(
                          fontSize: 12,
                          color: tokens.textSecondary,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: topApps.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final item = topApps[index] as Map<String, dynamic>;
                        final exe = item['executableName'] as String? ?? '';
                        final display = item['displayName'] as String? ?? exe;
                        final ramMb =
                            (item['ramMb'] as num?)?.toDouble() ?? 0.0;
                        final count =
                            (item['instanceCount'] as num?)?.toInt() ?? 1;
                        final pids =
                            (item['pids'] as List<dynamic>?)?.cast<int>() ??
                                <int>[];

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: tokens.borderSubtle,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '$display (${count}x)',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '${ramMb.toStringAsFixed(1)} MB',
                                      style: AppTheme.mono(
                                        context,
                                        fontSize: 11,
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton(
                                onPressed: () => onKillApp(exe, pids),
                                style: FilledButton.styleFrom(
                                  backgroundColor: tokens.accent,
                                  foregroundColor: tokens.onAccent,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(54, 28),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                                child: const Text(
                                  'Kill',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isPurging ? null : onPurgeRam,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primary,
                  foregroundColor: tokens.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: const Icon(Icons.cleaning_services_rounded, size: 15),
                label: Text(
                  isPurging ? 'Purging RAM...' : 'Purge RAM Now',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onOpenDashboard,
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  side: BorderSide(color: tokens.borderSubtle, width: 1),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'Open Full Dashboard',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniGaugeCard extends StatelessWidget {
  const _MiniGaugeCard({
    required this.label,
    required this.percent,
    required this.detail,
    required this.barColor,
  });

  final String label;
  final double percent;
  final String detail;
  final Color barColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                label,
                style: AppTheme.mono(
                  context,
                  fontSize: 10,
                  color: tokens.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                '${percent.toStringAsFixed(0)}%',
                style: AppTheme.mono(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: tokens.surfaceSubtle,
              color: barColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: AppTheme.mono(
              context,
              fontSize: 10,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
