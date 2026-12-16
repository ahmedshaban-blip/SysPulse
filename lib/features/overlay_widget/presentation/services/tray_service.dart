import 'dart:io';

import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';

import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';

/// Native Windows System Tray controller (`tray_manager`).
/// - Left-click toggles the anchored 360x480 System Tray Quick-Action Popup.
/// - Right-click opens a native context menu for Dashboard, RAM Purge,
///   Floating Overlay Widget, and full process exit.
class TrayService with TrayListener {
  TrayService({
    required OverlayCubit overlayCubit,
    required OptimizerCubit optimizerCubit,
  })  : _overlayCubit = overlayCubit,
        _optimizerCubit = optimizerCubit;

  final OverlayCubit _overlayCubit;
  final OptimizerCubit _optimizerCubit;

  Future<void> initialize() async {
    if (!Platform.isWindows) return;
    trayManager.addListener(this);

    final iconPath = File('windows/runner/resources/app_icon.ico').existsSync()
        ? 'windows/runner/resources/app_icon.ico'
        : 'assets/icons/app_icon.ico';

    if (File(iconPath).existsSync()) {
      await trayManager.setIcon(iconPath);
    }
    await trayManager.setToolTip('SysPulse — Quvlox Core Telemetry');

    await trayManager.setContextMenu(
      Menu(
        items: <MenuItem>[
          MenuItem(
            key: 'open_dashboard',
            label: 'Open SysPulse Dashboard',
          ),
          MenuItem(
            key: 'purge_ram',
            label: 'Purge RAM Now',
          ),
          MenuItem(
            key: 'toggle_overlay',
            label: 'Toggle Floating Widget',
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
      case 'purge_ram':
        _optimizerCubit.purgeRamNow();
      case 'toggle_overlay':
        _overlayCubit.toggleFloatingWidget();
      case 'exit_app':
        windowManager.destroy();
        exit(0);
    }
  }

  void dispose() {
    trayManager.removeListener(this);
  }
}
