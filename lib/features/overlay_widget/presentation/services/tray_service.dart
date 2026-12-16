import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/windows/syspulse_icon_builder.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';

/// Native Windows System Tray controller (`tray_manager`).
/// - Resolves the `.ico` icon from the bundled Flutter assets directory
///   (or generates it automatically in temp if missing) so the tray icon
///   ALWAYS registers with Windows `Shell_NotifyIcon`.
/// - Left-click toggles the anchored 360x480 System Tray Quick-Action Popup.
/// - Rapid double left-click restores the Main Dashboard window.
/// - Right-click opens the native context menu.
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

    // Fallback: synthesize multi-resolution Quvlox `.ico` into temp folder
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
            label: 'Exit SysPulse (Stop Watchdog)',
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
      case 'purge_ram':
        _optimizerCubit.purgeRamNow();
      case 'toggle_overlay':
        _overlayCubit.toggleFloatingWidget();
      case 'exit_app':
        windowManager.setPreventClose(false);
        windowManager.destroy();
        exit(0);
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
