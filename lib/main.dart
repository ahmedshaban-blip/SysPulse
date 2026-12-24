import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'core/di/injection_container.dart';
import 'core/ipc/multi_window_ipc_service.dart';
import 'core/theme/app_theme.dart';
import 'core/windows/startup_registration_service.dart';
import 'features/app_blocker/presentation/cubit/blocker_cubit.dart';
import 'features/dashboard/presentation/pages/main_dashboard_page.dart';
import 'features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import 'features/focus_mode/presentation/cubit/focus_mode_cubit.dart';
import 'features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'features/overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import 'features/overlay_widget/presentation/services/tray_service.dart';
import 'features/port_monitor/presentation/cubit/port_monitor_cubit.dart';
import 'features/process_manager/presentation/cubit/process_cubit.dart';
import 'features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';
import 'features/apps_manager/presentation/cubit/apps_manager_cubit.dart';
import 'features/auto_updater/presentation/cubit/update_cubit.dart';
import 'features/auto_updater/presentation/widgets/update_check_host.dart';
import 'features/services_manager/presentation/cubit/services_manager_cubit.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  final launchedFromStartup =
      StartupRegistrationService.launchedFromStartup(args);

  await configureDependencies();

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
      if (launchedFromStartup) {
        // Started by the Windows startup entry: the widget is the window, and
        // the dashboard stays closed until it is asked for.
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
  if (launchedFromStartup) {
    // The whole service runs here, with the dashboard never shown.
    await overlayCubit.showFloatingWidget();
  }
  final optimizerCubit = sl<OptimizerCubit>()..startTelemetryStream();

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
    await widget.overlayCubit.hideToSystemTray();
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
        BlocProvider<ServicesManagerCubit>.value(
          value: widget.servicesManagerCubit,
        ),
        BlocProvider<OverlayCubit>.value(value: widget.overlayCubit),
      ],
      child: BlocBuilder<OverlayCubit, overlay.OverlayState>(
        buildWhen: (prev, curr) => prev.themeMode != curr.themeMode,
        builder: (context, state) {
          return MaterialApp(
            title: 'SysPulse',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: state.themeMode,
            home: const UpdateCheckHost(child: MainDashboardPage()),
          );
        },
      ),
    );
  }
}
