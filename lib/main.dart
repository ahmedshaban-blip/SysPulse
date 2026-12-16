import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:window_manager/window_manager.dart';

import 'core/di/injection_container.dart';
import 'core/ipc/multi_window_ipc_service.dart';
import 'core/theme/app_theme.dart';
import 'features/app_blocker/presentation/cubit/blocker_cubit.dart';
import 'features/dashboard/presentation/pages/main_dashboard_page.dart';
import 'features/disk_cleaner/presentation/cubit/cleaner_cubit.dart';
import 'features/overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'features/overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import 'features/overlay_widget/presentation/services/tray_service.dart';
import 'features/overlay_widget/presentation/windows/floating_overlay_window.dart';
import 'features/overlay_widget/presentation/windows/tray_popup_window.dart';
import 'features/process_manager/presentation/cubit/process_cubit.dart';
import 'features/ram_optimizer/presentation/cubit/optimizer_cubit.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Secondary lightweight surfaces spawned via `desktop_multi_window`
  if (args.isNotEmpty && args.first == 'multi_window' && args.length >= 3) {
    final windowId = int.tryParse(args[1]) ?? 1;
    final payload = jsonDecode(args[2]) as Map<String, dynamic>;
    final windowType = payload['windowType'] as String? ?? 'tray_popup';
    final isDarkMode = payload['isDarkMode'] as bool? ?? true;
    final telemetry =
        (payload['telemetry'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    if (windowType == 'floating_overlay') {
      runApp(
        FloatingOverlayWindowApp(
          windowId: windowId,
          initialDarkMode: isDarkMode,
          initialTelemetry: telemetry,
        ),
      );
      return;
    }

    runApp(
      TrayPopupWindowApp(
        windowId: windowId,
        initialDarkMode: isDarkMode,
        initialTelemetry: telemetry,
      ),
    );
    return;
  }

  // Primary Window (Main Full Dashboard + System Tray + Watchdog Engine)
  await configureDependencies();

  if (Platform.isWindows) {
    await windowManager.ensureInitialized();
    const windowOptions = WindowOptions(
      size: Size(1240, 800),
      minimumSize: Size(1024, 680),
      center: true,
      title: 'SysPulse',
      titleBarStyle: TitleBarStyle.hidden,
    );
    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.setPreventClose(true);
      await windowManager.show();
      await windowManager.focus();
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
  final optimizerCubit = sl<OptimizerCubit>()..startTelemetryStream();
  final overlayCubit = sl<OverlayCubit>()..initializeIpcCallbacks();

  final trayService = TrayService(
    overlayCubit: overlayCubit,
    optimizerCubit: optimizerCubit,
  );
  await trayService.initialize();

  runApp(
    SysPulseMainApp(
      processCubit: processCubit,
      blockerCubit: blockerCubit,
      optimizerCubit: optimizerCubit,
      cleanerCubit: cleanerCubit,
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
    required this.overlayCubit,
    required this.trayService,
  });

  final ProcessCubit processCubit;
  final BlockerCubit blockerCubit;
  final OptimizerCubit optimizerCubit;
  final CleanerCubit cleanerCubit;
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
    // Closing the main window hides SysPulse cleanly to the System Tray
    // so the background Watchdog and Floating Widget stay active.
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
            home: const MainDashboardPage(),
          );
        },
      ),
    );
  }
}
