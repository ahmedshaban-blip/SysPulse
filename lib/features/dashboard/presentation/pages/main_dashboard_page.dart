import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../app_blocker/presentation/pages/app_blocker_view.dart';
import '../../../apps_manager/presentation/pages/apps_manager_view.dart';
import '../../../disk_cleaner/presentation/pages/disk_cleaner_view.dart';
import '../../../focus_mode/presentation/pages/focus_mode_view.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import '../../../port_monitor/presentation/pages/port_monitor_view.dart';
import '../../../process_manager/presentation/pages/process_monitor_view.dart';
import '../../../ram_optimizer/presentation/pages/ram_optimizer_view.dart';
import '../../../services_manager/presentation/pages/services_manager_view.dart';
import '../../../settings/presentation/pages/settings_view.dart';
import '../../../solo_mode/presentation/pages/solo_mode_view.dart';
import '../../../windows_update/presentation/pages/windows_update_view.dart';
import '../widgets/custom_title_bar.dart';
import '../widgets/hero_system_health_card.dart';
import '../widgets/sidebar_navigation.dart';

class MainDashboardPage extends StatelessWidget {
  const MainDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;

    return Scaffold(
      backgroundColor: tokens.background,
      body: Column(
        children: <Widget>[
          const CustomTitleBar(),
          Expanded(
            child: Row(
              children: <Widget>[
                const SidebarNavigation(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: <Widget>[
                        const HeroSystemHealthCard(),
                        const SizedBox(height: 14),
                        Expanded(
                          child:
                              BlocBuilder<OverlayCubit, overlay.OverlayState>(
                            builder: (BuildContext context,
                                overlay.OverlayState state) {
                              return switch (state.activeTab) {
                                overlay.DashboardTab.processMonitor =>
                                  const ProcessMonitorView(),
                                overlay.DashboardTab.ramOptimizer =>
                                  const RamOptimizerView(),
                                overlay.DashboardTab.diskCleaner =>
                                  const DiskCleanerView(),
                                overlay.DashboardTab.focusMode =>
                                  const FocusModeView(),
                                overlay.DashboardTab.soloMode =>
                                  const SoloModeView(),
                                overlay.DashboardTab.appBlocker =>
                                  const AppBlockerView(),
                                overlay.DashboardTab.portMonitor =>
                                  const PortMonitorView(),
                                overlay.DashboardTab.appsManager =>
                                  const AppsManagerView(),
                                overlay.DashboardTab.servicesManager =>
                                  const ServicesManagerView(),
                                overlay.DashboardTab.windowsUpdate =>
                                  const WindowsUpdateView(),
                                overlay.DashboardTab.settings =>
                                  const SettingsView(),
                              };
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
