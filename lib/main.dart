import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'core/app/launch_policy.dart';
import 'core/app/shutdown_coordinator.dart';
import 'core/app/syspulse_material_app.dart';
import 'core/diagnostics/launch_log.dart';
import 'core/diagnostics/legacy_data_migration.dart';
import 'core/diagnostics/startup_recovery.dart';
import 'core/di/injection_container.dart';
import 'core/ipc/multi_window_ipc_service.dart';
import 'core/maintenance/scheduled_maintenance_service.dart';
import 'core/windows/running_instance_quit.dart';
import 'core/app/widget_metric_sync.dart';
import 'core/windows/overlay_surface_port.dart';
import 'core/windows/native_windows_surfaces_bridge.dart';
import 'core/windows/single_instance_mutex.dart';
import 'core/windows/win32_process_service.dart';
import 'core/windows/startup_registration_service.dart';
import 'features/app_blocker/presentation/cubit/blocker_cubit.dart';
import 'features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import 'features/focus_mode/presentation/cubit/focus_mode_cubit.dart';
import 'features/settings/presentation/cubit/settings_state.dart';
import 'features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'features/overlay_widget/presentation/services/tray_service.dart';
import 'features/port_monitor/presentation/cubit/port_monitor_cubit.dart';
import 'features/process_manager/presentation/cubit/process_cubit.dart';
import 'features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import 'features/apps_manager/presentation/cubit/apps_manager_cubit.dart';
import 'features/auto_updater/presentation/cubit/update_cubit.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/services_manager/presentation/cubit/services_manager_cubit.dart';
import 'features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

/// The argument an installer passes to ask the running app to close.
const String quitArgument = '--quit';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // The launch writes itself down before anything else can fail. A start that
  // dies before there is a window used to leave nothing at all to read.
  // Before anything reads settings or opens the log: a build that carried the
  // template identity left its data in another folder.
  await LegacyDataMigration.run();

  final LaunchLog log = await LaunchLog.open();
  await log.note('launch', args.isEmpty ? '(no arguments)' : args.join(' '));

  try {
    await _start(args, log);
  } on Object catch (error, stack) {
    // Whatever got this far, the user gets a reason and a log path instead of a
    // process that vanishes.
    await log.failure('fatal', error, stack);
    await StartupRecovery.report(log, error);
  }
}

/// Runs one startup stage and records it. A stage that fails does not take the
/// rest of the launch with it: a tray icon the shell was not ready for used to
/// end in a process with no window, no widget and no icon.
Future<bool> _stage(
  LaunchLog log,
  String name,
  Future<void> Function() body,
) async {
  await log.note(name);
  try {
    await body();
    return true;
  } on Object catch (error, stack) {
    await log.failure('$name failed', error, stack);
    return false;
  }
}

/// A stage that may need the desktop to finish coming up, tried until it
/// works or the attempts run out. Returns true once [body] went through.
Future<bool> _retryStage(
  LaunchLog log,
  String name,
  Future<void> Function() body, {
  int attempts = 10,
  Duration delay = const Duration(seconds: 1),
}) async {
  for (int attempt = 1; attempt <= attempts; attempt++) {
    if (await _stage(log, '$name attempt $attempt', body)) return true;
    if (attempt < attempts) await Future<void>.delayed(delay);
  }
  return false;
}

/// Puts the dashboard on screen, so a launch whose widget or icon did not come
/// up still leaves something the user can see and use.
Future<void> _showDashboard(LaunchLog log) async {
  if (!Platform.isWindows) return;
  await _stage(log, 'show dashboard', () async {
    await windowManager.show();
    await windowManager.focus();
  });
}

Future<void> _start(List<String> args, LaunchLog log) async {
  // An installer (or anything else) can ask a running SysPulse to step aside
  // with `--quit`, and this process only sends the request and leaves.
  if (args.contains(quitArgument)) {
    await RunningInstanceQuit.requestShutdown();
    await log.note('quit requested');
    exit(0);
  }

  // The installer asks the app to register the logon task, so the entry it
  // creates is the same one the Settings switch creates, and it gets a real
  // exit code back instead of a swallowed one.
  if (args.contains(StartupRegistrationService.registerArgument)) {
    final bool registered = await StartupRegistrationService().setEnabled(true);
    await log.note('register startup', registered ? 'registered' : 'failed');
    exit(registered ? 0 : 1);
  }

  // The named mutex the installer watches. Held for the life of the process.
  final SingleInstanceMutex instanceMutex = SingleInstanceMutex.acquire();
  if (!instanceMutex.isHeld) {
    await log.note('single instance', 'no mutex on this platform');
  }

  final launchedFromStartup =
      StartupRegistrationService.launchedFromStartup(args);

  sl.registerSingleton<LaunchLog>(log);
  await configureDependencies();

  final SettingsCubit settingsCubit = sl<SettingsCubit>();
  await _stage(log, 'settings', settingsCubit.load);

  // The automatic jobs are told what the settings say before they may run
  // anything, and follow the screen from then on.
  final ScheduledMaintenanceService maintenance =
      sl<ScheduledMaintenanceService>()
        ..tempCleanupEnabled =
            settingsCubit.state.maintenance.tempCleanupEnabled
        ..cleanupInterval = settingsCubit.state.maintenance.tempCleanupInterval
        ..idlePurgeEnabled =
            settingsCubit.state.maintenance.purgeRamOnIdleEnabled
        ..lastCleanupAt = settingsCubit.state.maintenance.lastTempCleanupAt;
  settingsCubit.stream.listen((SettingsState state) {
    maintenance.tempCleanupEnabled = state.maintenance.tempCleanupEnabled;
    maintenance.cleanupInterval = state.maintenance.tempCleanupInterval;
    maintenance.idlePurgeEnabled = state.maintenance.purgeRamOnIdleEnabled;
  });
  settingsCubit.onPurgeRamOnFocusModeStartChanged =
      sl<FocusModeCubit>().setPurgeRamOnActivate;
  maintenance.start();

  bool startHidden = shouldStartMinimized(
    launchedFromStartup: launchedFromStartup,
    startMinimizedSetting: settingsCubit.state.general.startMinimized,
  );
  await log.note('start hidden', '$startHidden');

  // A second copy hands over to the running one unless the user turned that
  // setting off, in which case it opens as its own window.
  if (decideSecondLaunch(
        alreadyRunning: instanceMutex.alreadyExisted,
        singleInstanceEnabled: settingsCubit.state.general.singleInstance,
      ) ==
      SecondLaunchDecision.handOffToRunningInstance) {
    await _stage(log, 'hand off', () async {
      if (Platform.isWindows) {
        NativeWindowsSurfacesBridge().restoreMainWindowNative();
      }
    });
    await log.note('handed off to the running instance');
    exit(0);
  }

  if (Platform.isWindows) {
    await _stage(log, 'window', () async {
      await windowManager.ensureInitialized();
      const windowOptions = WindowOptions(
        size: Size(1280, 820),
        minimumSize: Size(1060, 680),
        center: true,
        title: 'SysPulse',
        titleBarStyle: TitleBarStyle.hidden,
      );
      await windowManager.waitUntilReadyToShow(windowOptions, () async {
        await windowManager.setPreventClose(true);
        if (startHidden) {
          // Started by the Windows startup entry with "start minimized" on: the
          // widget is the window, and the dashboard stays closed until asked.
          await windowManager.hide();
        } else {
          await windowManager.show();
          await windowManager.focus();
        }
      });
    });
  }

  final ipcService = sl<MultiWindowIpcService>();
  ipcService.initializeMainWindowHandler();

  final processCubit = sl<ProcessCubit>()
    ..notifyIpcReady()
    ..startPolling();

  // What SysPulse itself spends, written to the same log Settings exports, so a
  // user who feels a slow machine can send a number instead of an impression.
  // One line a minute: own CPU from the snapshot already taken, and how many
  // full process enumerations this app ran in that minute.
  final Win32ProcessService processService = sl<Win32ProcessService>();
  int lastSnapshots = processService.snapshotCount;
  Timer.periodic(const Duration(seconds: 60), (_) {
    final int now = processService.snapshotCount;
    final int scans = now - lastSnapshots;
    lastSnapshots = now;
    double ownCpu = 0;
    for (final app in processCubit.state.allApps) {
      if (app.executableName.toLowerCase() == 'syspulse.exe') {
        ownCpu = app.cpuPercent;
        break;
      }
    }
    // The frozen list rides on the same line: if a machine still lags, the log
    // says exactly what was suspended while it did.
    String frozen = '';
    try {
      final Set<String> names = sl<SoloModeCubit>().state.session.frozen;
      if (names.isNotEmpty) frozen = ' | frozen ${names.join(",")}';
    } catch (_) {
      // Solo Mode not built yet: nothing to report.
    }
    unawaited(log.note(
      'perf',
      'own cpu ${ownCpu.toStringAsFixed(1)}% | '
          'scans ${scans}/min | last ${processService.lastSnapshotMicros ~/ 1000}ms'
          ' | windows ${processService.lastVisibleWindowCount}'
          '$frozen',
    ));
  });
  final blockerCubit = sl<BlockerCubit>();
  await _stage(log, 'app blocker', blockerCubit.initialize);

  final cleanerCubit = sl<CleanerCubit>()..refreshDriveStats();
  final portMonitorCubit = sl<PortMonitorCubit>();
  final focusModeCubit = sl<FocusModeCubit>();
  final appsManagerCubit = sl<AppsManagerCubit>();
  final updateCubit = sl<UpdateCubit>();
  final servicesManagerCubit = sl<ServicesManagerCubit>();
  final overlayCubit = sl<OverlayCubit>()..initializeIpcCallbacks();
  // A start with Windows shows the widget every time, whatever the setting
  // says: the widget is the app when the dashboard is closed, and a start with
  // neither is a process nobody can see or reach. The desktop can still be
  // busy at logon, so it retries the way the tray icon does.
  bool widgetShown = false;
  if (launchedFromStartup) {
    widgetShown = await _retryStage(
      log,
      'floating widget',
      overlayCubit.showFloatingWidget,
    );
    await log.note('widget', widgetShown ? 'visible' : 'could not be created');
    if (!widgetShown) {
      startHidden = false;
      await _showDashboard(log);
    }
  }
  final optimizerCubit = sl<OptimizerCubit>()..startTelemetryStream();

  WidgetMetricSync(
    settings: settingsCubit,
    port: NativeOverlaySurfacePort(),
  ).start();

  final trayService = TrayService(
    overlayCubit: overlayCubit,
    optimizerCubit: optimizerCubit,
  );
  bool trayReady = false;
  await _stage(log, 'tray icon', () async {
    trayReady = await trayService.initialize(log: log);
  });

  await log.note('tray', trayReady ? 'icon present' : 'no icon');
  if (!trayReady) {
    // The icon is the way back to an app whose dashboard is closed, so if it
    // did not come up, show the dashboard rather than leave a process that
    // nobody can reach.
    startHidden = false;
    await _showDashboard(log);
  }
  await log.note(
    'ready',
    'dashboard hidden=$startHidden widget=$widgetShown tray=$trayReady',
  );

  optimizerCubit.stream.listen((optState) {
    trayService.updateTooltipStats(
      cpuPercent: optState.cpuPercent,
      ramPercent: optState.memoryStats.usedPercent,
    );
  });

  runApp(
    SysPulseMainApp(
      processCubit: processCubit,
      blockerCubit: blockerCubit,
      optimizerCubit: optimizerCubit,
      cleanerCubit: cleanerCubit,
      portMonitorCubit: portMonitorCubit,
      focusModeCubit: focusModeCubit,
      appsManagerCubit: appsManagerCubit,
      updateCubit: updateCubit,
      settingsCubit: settingsCubit,
      servicesManagerCubit: servicesManagerCubit,
      overlayCubit: overlayCubit,
      trayService: trayService,
    ),
  );
}

class SysPulseMainApp extends StatefulWidget {
  const SysPulseMainApp({
    super.key,
    required this.processCubit,
    required this.blockerCubit,
    required this.optimizerCubit,
    required this.cleanerCubit,
    required this.portMonitorCubit,
    required this.focusModeCubit,
    required this.appsManagerCubit,
    required this.updateCubit,
    required this.settingsCubit,
    required this.servicesManagerCubit,
    required this.overlayCubit,
    required this.trayService,
  });

  final ProcessCubit processCubit;
  final BlockerCubit blockerCubit;
  final OptimizerCubit optimizerCubit;
  final CleanerCubit cleanerCubit;
  final PortMonitorCubit portMonitorCubit;
  final FocusModeCubit focusModeCubit;
  final AppsManagerCubit appsManagerCubit;
  final UpdateCubit updateCubit;
  final SettingsCubit settingsCubit;
  final ServicesManagerCubit servicesManagerCubit;
  final OverlayCubit overlayCubit;
  final TrayService trayService;

  @override
  State<SysPulseMainApp> createState() => _SysPulseMainAppState();
}

class _SysPulseMainAppState extends State<SysPulseMainApp> with WindowListener {
  @override
  void initState() {
    super.initState();
    if (Platform.isWindows) {
      windowManager.addListener(this);
    }
  }

  @override
  void onWindowClose() async {
    // The title bar's X hides to the tray on its own; a close request that
    // reaches the window is Windows or an installer asking us to stop, and a
    // second one while the window is already in the tray always means quit.
    final bool visible =
        Platform.isWindows ? await windowManager.isVisible() : false;
    final CloseOutcome outcome = await sl<ShutdownCoordinator>()
        .handleWindowClose(windowVisible: visible);
    if (outcome == CloseOutcome.hidToTray) {
      await widget.overlayCubit.hideToSystemTray();
    }
  }

  @override
  void dispose() {
    if (Platform.isWindows) {
      windowManager.removeListener(this);
    }
    widget.trayService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<ProcessCubit>.value(value: widget.processCubit),
        BlocProvider<BlockerCubit>.value(value: widget.blockerCubit),
        BlocProvider<OptimizerCubit>.value(value: widget.optimizerCubit),
        BlocProvider<CleanerCubit>.value(value: widget.cleanerCubit),
        BlocProvider<PortMonitorCubit>.value(value: widget.portMonitorCubit),
        BlocProvider<FocusModeCubit>.value(value: widget.focusModeCubit),
        BlocProvider<AppsManagerCubit>.value(value: widget.appsManagerCubit),
        BlocProvider<UpdateCubit>.value(value: widget.updateCubit),
        BlocProvider<SettingsCubit>.value(value: widget.settingsCubit),
        BlocProvider<ServicesManagerCubit>.value(
          value: widget.servicesManagerCubit,
        ),
        BlocProvider<OverlayCubit>.value(value: widget.overlayCubit),
      ],
      child: const SysPulseMaterialApp(),
    );
  }
}
