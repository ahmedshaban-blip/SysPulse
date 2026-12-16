import 'dart:convert';
import 'dart:io';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart' hide OverlayState;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/windows/sub_window_win32_helper.dart';
import 'overlay_state.dart';

class OverlayCubit extends Cubit<OverlayState> {
  OverlayCubit({
    required SharedPreferences prefs,
    required MultiWindowIpcService ipcService,
  })  : _prefs = prefs,
        _ipcService = ipcService,
        super(
          OverlayState(
            themeMode: (prefs.getBool('syspulse_dark_mode') ?? true)
                ? ThemeMode.dark
                : ThemeMode.light,
          ),
        );

  final SharedPreferences _prefs;
  final MultiWindowIpcService _ipcService;

  void initializeIpcCallbacks() {
    _ipcService.onOpenDashboardRequested = () async {
      await restoreMainDashboard();
    };
    _ipcService.onToggleOverlayRequested = () async {
      await toggleFloatingWidget();
    };
    _ipcService.onTrayPopupClosed = () {
      if (state.trayPopupWindowId != null) {
        _ipcService.unregisterSubWindow(state.trayPopupWindowId!);
        emit(state.copyWith(clearTrayPopup: true));
      }
    };
  }

  Future<void> toggleThemeMode() async {
    final nextDark = state.themeMode != ThemeMode.dark;
    await _prefs.setBool('syspulse_dark_mode', nextDark);
    emit(state.copyWith(themeMode: nextDark ? ThemeMode.dark : ThemeMode.light));
  }

  void selectTab(DashboardTab tab) {
    emit(state.copyWith(activeTab: tab));
  }

  Future<void> hideToSystemTray() async {
    if (!Platform.isWindows) return;
    await windowManager.setSkipTaskbar(true);
    await windowManager.hide();
  }

  Future<void> restoreMainDashboard() async {
    if (!Platform.isWindows) return;
    await windowManager.setSkipTaskbar(false);
    await windowManager.show();
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    await windowManager.focus();
  }

  Future<void> toggleFloatingWidget() async {
    if (!Platform.isWindows) return;

    final existingHwnd =
        SubWindowWin32Helper.findWindowByTitle('SysPulse Overlay');
    if (state.floatingWidgetWindowId != null && existingHwnd != 0) {
      final id = state.floatingWidgetWindowId!;
      try {
        await WindowController.fromWindowId(id).close();
      } catch (_) {}
      _ipcService.unregisterSubWindow(id);
      emit(state.copyWith(clearFloatingWidget: true));
      return;
    }

    if (state.floatingWidgetWindowId != null) {
      _ipcService.unregisterSubWindow(state.floatingWidgetWindowId!);
      emit(state.copyWith(clearFloatingWidget: true));
    }

    final controller = await DesktopMultiWindow.createWindow(
      jsonEncode(<String, dynamic>{
        'windowType': 'floating_overlay',
        'isDarkMode': state.themeMode == ThemeMode.dark,
        'telemetry': _ipcService.latestTelemetry,
      }),
    );

    await controller.setFrame(const Offset(48, 48) & const Size(220, 64));
    await controller.setTitle('SysPulse Overlay');
    await controller.show();

    _ipcService.registerSubWindow(controller.windowId);
    emit(state.copyWith(floatingWidgetWindowId: controller.windowId));
  }

  Future<void> toggleTrayPopup() async {
    if (!Platform.isWindows) return;

    final existingHwnd =
        SubWindowWin32Helper.findWindowByTitle('SysPulse Quick Telemetry');
    if (state.trayPopupWindowId != null && existingHwnd != 0) {
      final id = state.trayPopupWindowId!;
      try {
        await WindowController.fromWindowId(id).close();
      } catch (_) {}
      _ipcService.unregisterSubWindow(id);
      emit(state.copyWith(clearTrayPopup: true));
      return;
    }

    if (state.trayPopupWindowId != null) {
      _ipcService.unregisterSubWindow(state.trayPopupWindowId!);
      emit(state.copyWith(clearTrayPopup: true));
    }

    final anchor = SubWindowWin32Helper.getTrayAnchorCoords(
      popupWidth: 360,
      popupHeight: 480,
    );

    final controller = await DesktopMultiWindow.createWindow(
      jsonEncode(<String, dynamic>{
        'windowType': 'tray_popup',
        'isDarkMode': state.themeMode == ThemeMode.dark,
        'telemetry': _ipcService.latestTelemetry,
      }),
    );

    await controller.setFrame(
      Offset(anchor.x.toDouble(), anchor.y.toDouble()) &
          const Size(360, 480),
    );
    await controller.setTitle('SysPulse Quick Telemetry');
    await controller.show();

    _ipcService.registerSubWindow(controller.windowId);
    emit(state.copyWith(trayPopupWindowId: controller.windowId));
  }
}
