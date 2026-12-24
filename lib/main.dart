import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'core/app/launch_policy.dart';
import 'core/app/shutdown_coordinator.dart';
import 'core/app/syspulse_material_app.dart';
import 'core/di/injection_container.dart';
import 'core/ipc/multi_window_ipc_service.dart';
import 'core/windows/running_instance_quit.dart';
import 'core/app/widget_metric_sync.dart';
import 'core/windows/overlay_surface_port.dart';
import 'core/windows/native_windows_surfaces_bridge.dart';
import 'core/windows/single_instance_mutex.dart';
import 'core/windows/startup_registration_service.dart';
import 'features/app_blocker/presentation/cubit/blocker_cubit.dart';
import 'features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import 'features/focus_mode/presentation/cubit/focus_mode_cubit.dart';
import 'features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'features/overlay_widget/presentation/services/tray_service.dart';
import 'features/port_monitor/presentation/cubit/port_monitor_cubit.dart';
import 'features/process_manager/presentation/cubit/process_cubit.dart';
import 'features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import 'features/apps_manager/presentation/cubit/apps_manager_cubit.dart';
import 'features/auto_updater/presentation/cubit/update_cubit.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/services_manager/presentation/cubit/services_manager_cubit.dart';

/// The argument an installer passes to ask the running app to close.
const String quitArgument = '--quit';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // An installer (or anything else) can ask a running SysPulse to step aside
  // with `--quit`, and this process only sends the request and leaves.
  if (args.contains(quitArgument)) {
    await RunningInstanceQuit.requestShutdown();
    exit(0);
  }

  // The named mutex the installer watches. Held for the life of the process.
  final SingleInstanceMutex instanceMutex = SingleInstanceMutex.acquire();
  if (!instanceMutex.isHeld) {
    // Nothing to watch for on this platform; the app still starts.
  }

  final launchedFromStartup =
      StartupRegistrationService.launchedFromStartup(args);

  await configureDependencies();

  final SettingsCubit settingsCubit = sl<SettingsCubit>();
  await settingsCubit.load();

  final bool startHidden = shouldStartMinimized(
    launchedFromStartup: launchedFromStartup,
    startMinimizedSetting: settingsCubit.state.general.startMinimized,
  );

  // A second copy hands over to the running one unless the user turned that
  // setting off, in which case it opens as its own window.
  if (decideSecondLaunch(
        alreadyRunning: instanceMutex.alreadyExisted,
        singleInstanceEnabled: settingsCubit.state.general.singleInstance,
      ) ==
      SecondLaunchDecision.handOffToRunningInstance) {
    if (Platform.isWindows) {
      NativeWindowsSurfacesBridge().restoreMainWindowNative();
    }
    exit(0);
  }

  if (Platform.isWindows) {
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
        // widget is the window, and the dashboard stays closed until asked for.
        await windowManager.hide();
      } else {
        await windowManager.show();
        await windowManager.focus();
      }
    });
  }

  final ipcService = sl<MultiWindowIpcService>();
  ipcService.initializeMainWindowHandler();

  final processCubit = sl<ProcessCubit>()
    ..notifyIpcReady()
    ..startPolling();
  final blockerCubit = sl<BlockerCubit>();
  await blockerCubit.initialize();

  final cleanerCubit = sl<CleanerCubit>()..refreshDriveStats();
  final portMonitorCubit = sl<PortMonitorCubit>();
  final focusModeCubit = sl<FocusModeCubit>();
  final appsManagerCubit = sl<AppsManagerCubit>();
  final updateCubit = sl<UpdateCubit>();
  final servicesManagerCubit = sl<ServicesManagerCubit>();
  final overlayCubit = sl<OverlayCubit>()..initializeIpcCallbacks();
  if (startHidden) {
    // The whole service runs here, with the dashboard never shown.
    await overlayCubit.showFloatingWidget();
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
  await trayService.initialize();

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

class _SysPulseMainAppState extends State<SysPulseMainApp>
    with WindowListener {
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
