import 'dart:io';

import 'package:flutter/material.dart' hide OverlayState;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/ipc/multi_window_ipc_service.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/windows/native_windows_surfaces_bridge.dart';
import '../../../process_manager/presentation/cubit/process_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../../settings/domain/entities/app_language.dart';
import 'overlay_state.dart';

class OverlayCubit extends Cubit<OverlayState> {
  OverlayCubit({
    required SharedPreferences prefs,
    required MultiWindowIpcService ipcService,
  })  : _prefs = prefs,
        _ipcService = ipcService,
        _bridge = NativeWindowsSurfacesBridge(),
        super(
          OverlayState(
            themeMode: (prefs.getBool('syspulse_dark_mode') ?? true)
                ? ThemeMode.dark
                : ThemeMode.light,
          ),
        );

  final SharedPreferences _prefs;
  final MultiWindowIpcService _ipcService;

  /// The words its toasts use; the shell sets the language.
  AppStrings strings = AppStrings.of(AppLanguage.english);

  void setStrings(AppStrings next) => strings = next;
  final NativeWindowsSurfacesBridge _bridge;

  void initializeIpcCallbacks() {
    _bridge.onOpenDashboard = () {
      restoreMainDashboard();
    };
    _bridge.onOverlayHidden = () {
      if (!isClosed) {
        emit(state.copyWith(clearFloatingWidget: true));
      }
    };
    _bridge.onPurgeRam = () async {
      final result = await sl<OptimizerCubit>().purgeRamNow();
      final freedMb = result?.freedMb ?? 0.0;
      _bridge.showOverlayToast(
        freedMb > 0
            ? fillTemplate(strings.toastFreed, <String, String>{
                'mb': freedMb.toStringAsFixed(0),
              })
            : strings.toastStandby,
      );
    };
    _bridge.onKillProcess = (exe, pids) {
      sl<ProcessCubit>().killByExecutableAndPids(exe, pids);
    };
    _bridge.startListening();

    _ipcService.onOpenDashboardRequested = restoreMainDashboard;
    _ipcService.onToggleOverlayRequested = toggleFloatingWidget;
    _ipcService.onTelemetryUpdated = (payload) {
      _bridge.updateTelemetry(
        isDarkMode: state.themeMode == ThemeMode.dark,
        telemetry: payload,
      );
    };
  }

  Future<void> toggleThemeMode() async {
    final nextDark = state.themeMode != ThemeMode.dark;
    await _prefs.setBool('syspulse_dark_mode', nextDark);
    emit(
        state.copyWith(themeMode: nextDark ? ThemeMode.dark : ThemeMode.light));
    _bridge.updateTelemetry(
      isDarkMode: nextDark,
      telemetry: _ipcService.latestTelemetry,
    );
  }

  void selectTab(DashboardTab tab) {
    if (tab == state.activeTab) return;
    // Picking a tab while Settings is open leaves Settings; picking one from
    // anywhere else remembers where the user was, for Esc to come back to.
    if (state.activeTab == DashboardTab.settings) {
      emit(state.copyWith(activeTab: tab));
      return;
    }
    emit(state.copyWith(previousTab: state.activeTab, activeTab: tab));
  }

  /// Settings is a surface of this shell, not a screen pushed on top of it:
  /// the sidebar and the title bar stay where they are.
  void openSettings() {
    if (state.activeTab == DashboardTab.settings) return;
    emit(
      state.copyWith(
        previousTab: state.activeTab,
        activeTab: DashboardTab.settings,
      ),
    );
  }

  /// Esc, or picking another tab: back to the surface he came from.
  void closeSettings() {
    if (state.activeTab != DashboardTab.settings) return;
    emit(state.copyWith(activeTab: state.previousTab));
  }

  /// Hides the main dashboard directly via Win32 `SW_HIDE` (never stalls on
  /// `window_manager.setSkipTaskbar`) while keeping System Tray & Watchdog active.
  Future<void> hideToSystemTray() async {
    if (!Platform.isWindows) return;
    _bridge.hideMainWindowNative();
    try {
      await windowManager.hide();
    } catch (_) {}
  }

  Future<void> restoreMainDashboard() async {
    if (!Platform.isWindows) return;
    _bridge.hideTrayPopup();
    _bridge.restoreMainWindowNative();
    try {
      await windowManager.show();
      if (await windowManager.isMinimized()) {
        await windowManager.restore();
      }
      await windowManager.focus();
    } catch (_) {}
  }

  /// Launches or hides the native Win32 Always-on-Top Floating Screen Widget.
  Future<void> toggleFloatingWidget() async {
    if (!Platform.isWindows) return;

    if (state.isFloatingWidgetOpen) {
      _bridge.hideOverlay();
      emit(state.copyWith(clearFloatingWidget: true));
      return;
    }

    _bridge.updateTelemetry(
      isDarkMode: state.themeMode == ThemeMode.dark,
      telemetry: _ipcService.latestTelemetry,
    );
    _bridge.showOverlay();
    emit(state.copyWith(floatingWidgetWindowId: 1));
  }

  /// Brings the floating widget up without touching the dashboard, used when
  /// the app is launched by its Windows startup entry.
  Future<void> showFloatingWidget() async {
    if (!Platform.isWindows) return;
    if (state.isFloatingWidgetOpen) return;
    _bridge.updateTelemetry(
      isDarkMode: state.themeMode == ThemeMode.dark,
      telemetry: _ipcService.latestTelemetry,
    );
    _bridge.showOverlay();
    emit(state.copyWith(floatingWidgetWindowId: 1));
  }

  /// Toggles the native Win32 360x480 System Tray Quick-Action Popup.
  Future<void> toggleTrayPopup() async {
    if (!Platform.isWindows) return;
    _bridge.updateTelemetry(
      isDarkMode: state.themeMode == ThemeMode.dark,
      telemetry: _ipcService.latestTelemetry,
    );
    _bridge.toggleTrayPopup();
  }

  @override
  Future<void> close() {
    _bridge.hideOverlay();
    _bridge.hideTrayPopup();
    _bridge.dispose();
    return super.close();
  }
}
