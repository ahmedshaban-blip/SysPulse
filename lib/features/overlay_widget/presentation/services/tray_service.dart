import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/windows/syspulse_icon_builder.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';

/// Native Windows System Tray controller (`tray_manager`).
/// - Always keeps the SysPulse icon active in the Windows Notification Area.
/// - Single left-click toggles the native Win32 360x480 Quick-Action Popup.
/// - Double left-click restores the Main Dashboard immediately.
/// - Right-click opens the native context menu (including Focus Mode & safe exit).
class TrayService with TrayListener {
  TrayService({
    required OverlayCubit overlayCubit,
    required OptimizerCubit optimizerCubit,
  })  : _overlayCubit = overlayCubit,
        _optimizerCubit = optimizerCubit;

  final OverlayCubit _overlayCubit;
  final OptimizerCubit _optimizerCubit;
  DateTime? _lastLeftClickAt;

  Future<String> _resolveTrayIconPath() async {
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      p.join(exeDir, 'syspulse_quvlox.ico'),
      p.join(exeDir, 'data', 'flutter_assets', 'assets', 'icons', 'app_icon.ico'),
      p.join('assets', 'icons', 'app_icon.ico'),
      p.join('windows', 'runner', 'resources', 'app_icon.ico'),
    ];

    for (final candidate in candidates) {
      final f = File(candidate);
      if (await f.exists() && await f.length() > 100) {
        return f.absolute.path;
      }
    }

    final fallbackPath = p.join(
      Directory.systemTemp.path,
      'syspulse_quvlox_tray.ico',
    );
    return SysPulseIconBuilder.ensureIcoFile(fallbackPath);
  }

  Future<void> initialize() async {
    if (!Platform.isWindows) return;
    trayManager.addListener(this);

    final iconPath = await _resolveTrayIconPath();
    await trayManager.setIcon(iconPath);
    await trayManager.setToolTip('SysPulse — Quvlox Core Telemetry');

    await trayManager.setContextMenu(
      Menu(
        items: <MenuItem>[
          MenuItem(
            key: 'open_dashboard',
            label: 'Open SysPulse Dashboard',
          ),
          MenuItem(
            key: 'quick_popup',
            label: 'Quick Action Popup',
          ),
          MenuItem(
            key: 'toggle_focus',
            label: 'Toggle Focus & Game Mode',
          ),
          MenuItem(
            key: 'purge_ram',
            label: 'Purge RAM Now',
          ),
          MenuItem(
            key: 'toggle_overlay',
            label: 'Toggle Floating Screen Widget',
          ),
          MenuItem.separator(),
          MenuItem(
            key: 'exit_app',
            label: 'Exit SysPulse (Resume Apps & Stop Watchdog)',
          ),
        ],
      ),
    );
  }

  Future<void> updateTooltipStats({
    required double cpuPercent,
    required double ramPercent,
  }) async {
    if (!Platform.isWindows) return;
    await trayManager.setToolTip(
      'SysPulse • CPU: ${cpuPercent.toStringAsFixed(0)}% | RAM: ${ramPercent.toStringAsFixed(0)}%',
    );
  }

  @override
  void onTrayIconMouseDown() {
    final now = DateTime.now();
    final prev = _lastLeftClickAt;
    _lastLeftClickAt = now;

    if (prev != null && now.difference(prev).inMilliseconds <= 400) {
      _overlayCubit.restoreMainDashboard();
      return;
    }

    _overlayCubit.toggleTrayPopup();
  }

  @override
  void onTrayIconRightMouseDown() {
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    switch (menuItem.key) {
      case 'open_dashboard':
        _overlayCubit.restoreMainDashboard();
      case 'quick_popup':
        _overlayCubit.toggleTrayPopup();
      case 'toggle_focus':
        sl<FocusModeCubit>().toggleFocusMode();
      case 'purge_ram':
        _optimizerCubit.purgeRamNow();
      case 'toggle_overlay':
        _overlayCubit.toggleFloatingWidget();
      case 'exit_app':
        // Safety: always resume any suspended apps before terminating SysPulse
        sl<ProcessCubit>().resumeAllSuspended();
        windowManager.setPreventClose(false);
        windowManager.destroy();
        exit(0);
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
