import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:tray_manager/tray_manager.dart';
import '../../../../core/windows/native_windows_surfaces_bridge.dart';
import '../../../../core/l10n/l10n_fill.dart';

import '../../../../core/app/shutdown_coordinator.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/diagnostics/launch_log.dart';
import '../../../../core/windows/syspulse_icon_builder.dart';
import 'tray_menu.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import '../../../settings/domain/entities/app_language.dart';
import '../../../settings/domain/entities/widget_layer_mode.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../settings/presentation/cubit/settings_state.dart';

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
      p.join(
          exeDir, 'data', 'flutter_assets', 'assets', 'icons', 'app_icon.ico'),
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

  /// Brings the tray icon up, retrying while the shell is not ready.
  ///
  /// A logon task can beat Explorer to the desktop: the first Shell_NotifyIcon
  /// call fails, and that exception used to end the whole process, which is a
  /// launch with no window, no widget and no icon. Returns true once the icon
  /// is up.
  Future<bool> initialize({
    LaunchLog log = const LaunchLog.silent(),
    int attempts = 10,
    Duration retryDelay = const Duration(seconds: 1),
  }) async {
    if (!Platform.isWindows) return false;
    trayManager.addListener(this);
    for (int attempt = 1; attempt <= attempts; attempt++) {
      try {
        await _installTray();
        await log.note(
          LaunchStage.trayIcon,
          LaunchStage.trayIconReady(attempt),
        );
        return true;
      } on Object catch (error, stack) {
        await log.failure(LaunchStage.trayIconAttempt(attempt), error, stack);
        if (attempt >= attempts) break;
        await Future<void>.delayed(retryDelay);
      }
    }
    return false;
  }

  Future<void> _installTray() async {
    final iconPath = await _resolveTrayIconPath();
    await trayManager.setIcon(iconPath);
    await trayManager.setToolTip(
      AppStrings.of(sl<SettingsCubit>().state.general.language).trayTitle,
    );

    await setContextMenu();
    _pushNativeStrings();
    listenToLanguage();
  }

  /// The tray menu in the language the settings screen chose.
  Future<void> setContextMenu() async {
    final AppStrings strings = AppStrings.of(
      sl<SettingsCubit>().state.general.language,
    );
    _menuLanguage = sl<SettingsCubit>().state.general.language;
    _menuLayerMode = sl<SettingsCubit>().state.monitoring.widgetLayerMode;
    await trayManager.setContextMenu(
      buildTrayMenu(strings: strings, mode: _menuLayerMode),
    );
  }

  Future<void> updateTooltipStats({
    required double cpuPercent,
    required double ramPercent,
  }) async {
    if (!Platform.isWindows) return;
    await trayManager.setToolTip(
      fillTemplate(
        AppStrings.of(sl<SettingsCubit>().state.general.language).trayTooltip,
        <String, String>{
          'cpu': cpuPercent.toStringAsFixed(0),
          'ram': ramPercent.toStringAsFixed(0),
        },
      ),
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
  void onTrayMenuItemClick(MenuItem menuItem) async {
    switch (menuItem.key) {
      case 'open_dashboard':
        unawaited(_overlayCubit.restoreMainDashboard());
      case 'quick_popup':
        unawaited(_overlayCubit.toggleTrayPopup());
      case 'toggle_focus':
        unawaited(sl<FocusModeCubit>().toggleFocusMode());
      case 'purge_ram':
        unawaited(_optimizerCubit.purgeRamNow());
      case 'toggle_overlay':
        unawaited(_overlayCubit.toggleFloatingWidget());
      case 'widget_layer_top':
        unawaited(_setWidgetLayerMode(WidgetLayerMode.alwaysOnTop));
      case 'widget_layer_desktop':
        unawaited(_setWidgetLayerMode(WidgetLayerMode.desktopOnly));
      case 'exit_app':
        // The same shutdown a close request uses: suspended apps are resumed
        // before the process ends, and nothing else can run a second copy.
        await sl<ShutdownCoordinator>().requestExit();
    }
  }

  /// Writes the widget's layer mode from the tray and re-ticks the submenu, so
  /// the menu and the rest of the app never disagree about the stored value.
  Future<void> _setWidgetLayerMode(WidgetLayerMode mode) async {
    await sl<SettingsCubit>().setWidgetLayerMode(mode);
    await _refreshMenu();
  }

  /// Rebuilds the tray menu as soon as the language or the widget's layer mode
  /// changes, so the menu is never a screen behind the rest of the app.
  void listenToLanguage() {
    _languageSub ??= sl<SettingsCubit>().stream.listen((
      SettingsState state,
    ) {
      final AppLanguage language = state.general.language;
      final WidgetLayerMode mode = state.monitoring.widgetLayerMode;
      final bool languageChanged = language != _menuLanguage;
      if (!languageChanged && mode == _menuLayerMode) return;
      _menuLanguage = language;
      _menuLayerMode = mode;
      unawaited(_refreshMenu());
      if (languageChanged) _pushNativeStrings();
    });
  }

  AppLanguage _menuLanguage = AppLanguage.english;
  WidgetLayerMode _menuLayerMode = WidgetLayerMode.alwaysOnTop;
  StreamSubscription<SettingsState>? _languageSub;

  /// The tray popup and the floating widget draw their own words in C++, so
  /// the chosen language is handed across the mailbox the same way telemetry is.
  void _pushNativeStrings() {
    if (!Platform.isWindows) return;
    final AppStrings strings = AppStrings.of(
      sl<SettingsCubit>().state.general.language,
    );
    NativeWindowsSurfacesBridge().pushNativeStrings(<String>[
      strings.quickControlTitle,
      strings.live,
      strings.ramLoad,
      strings.cpuLoad,
      strings.diskPrefix,
      strings.gbFreeSuffix,
      strings.topApps,
      strings.loadingTelemetry,
      strings.kill,
      strings.purgingRam,
      strings.purgeRamNow,
      strings.openDashboard,
    ]);
  }

  Future<void> _refreshMenu() async {
    if (!Platform.isWindows) return;
    await setContextMenu();
  }

  void dispose() {
    _languageSub?.cancel();
    trayManager.removeListener(this);
  }
}
