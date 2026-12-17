import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../app_blocker/presentation/cubit/blocker_cubit.dart';
import '../../../app_blocker/presentation/cubit/blocker_state.dart';
import '../../../app_blocker/presentation/pages/app_blocker_view.dart';
import '../../../disk_cleaner/presentation/pages/disk_cleaner_view.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_cubit.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_state.dart';
import '../../../focus_mode/presentation/pages/focus_mode_view.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import '../../../port_monitor/presentation/pages/port_monitor_view.dart';
import '../../../process_manager/presentation/pages/process_monitor_view.dart';
import '../../../ram_optimizer/presentation/pages/ram_optimizer_view.dart';
import '../../../services_guard/presentation/pages/services_guard_view.dart';
import '../widgets/custom_title_bar.dart';
import '../widgets/hero_system_health_card.dart';

class MainDashboardPage extends StatelessWidget {
  const MainDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Scaffold(
      backgroundColor: tokens.background,
      body: Column(
        children: <Widget>[
          const CustomTitleBar(),
          Expanded(
            child: Row(
              children: <Widget>[
                const _SidebarNavigation(),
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
                            builder: (context, state) {
                              switch (state.activeTab) {
                                case overlay.DashboardTab.processMonitor:
                                  return const ProcessMonitorView();
                                case overlay.DashboardTab.ramOptimizer:
                                  return const RamOptimizerView();
                                case overlay.DashboardTab.diskCleaner:
                                  return const DiskCleanerView();
                                case overlay.DashboardTab.focusMode:
                                  return const FocusModeView();
                                case overlay.DashboardTab.appBlocker:
                                  return const AppBlockerView();
                                case overlay.DashboardTab.portMonitor:
                                  return const PortMonitorView();
                                case overlay.DashboardTab.servicesGuard:
                                  return const ServicesGuardView();
                              }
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

class _SidebarNavigation extends StatelessWidget {
  const _SidebarNavigation();

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      width: 228,
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(
          right: BorderSide(color: tokens.borderSubtle, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: BlocBuilder<OverlayCubit, overlay.OverlayState>(
        builder: (context, state) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'CORE TELEMETRY',
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _NavTile(
                icon: Icons.account_tree_outlined,
                label: 'Process Monitor',
                isSelected:
                    state.activeTab == overlay.DashboardTab.processMonitor,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.processMonitor),
              ),
              const SizedBox(height: 4),
              _NavTile(
                icon: Icons.memory_rounded,
                label: 'RAM & CPU Optimizer',
                isSelected:
                    state.activeTab == overlay.DashboardTab.ramOptimizer,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.ramOptimizer),
              ),
              const SizedBox(height: 4),
              _NavTile(
                icon: Icons.cleaning_services_outlined,
                label: 'C: Drive & Hunter',
                isSelected: state.activeTab == overlay.DashboardTab.diskCleaner,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.diskCleaner),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'EXECUTION & GUARD',
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              BlocBuilder<FocusModeCubit, FocusModeState>(
                builder: (context, focusState) {
                  return _NavTile(
                    icon: Icons.bolt_rounded,
                    label: 'Focus & Game Mode',
                    badgeText: focusState.isActive ? 'ON' : null,
                    isSelected:
                        state.activeTab == overlay.DashboardTab.focusMode,
                    onTap: () => context
                        .read<OverlayCubit>()
                        .selectTab(overlay.DashboardTab.focusMode),
                  );
                },
              ),
              const SizedBox(height: 4),
              _NavTile(
                icon: Icons.block_flipped,
                label: 'App Blocker & Freeze',
                isSelected: state.activeTab == overlay.DashboardTab.appBlocker,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.appBlocker),
              ),
              const SizedBox(height: 4),
              _NavTile(
                icon: Icons.lan_outlined,
                label: 'Port & Net Killer',
                isSelected: state.activeTab == overlay.DashboardTab.portMonitor,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.portMonitor),
              ),
              const SizedBox(height: 4),
              _NavTile(
                icon: Icons.miscellaneous_services_outlined,
                label: 'Safe Services Guard',
                isSelected:
                    state.activeTab == overlay.DashboardTab.servicesGuard,
                onTap: () => context
                    .read<OverlayCubit>()
                    .selectTab(overlay.DashboardTab.servicesGuard),
              ),
              const Spacer(),
              // Admin / UAC Elevation Status Card
              BlocBuilder<BlockerCubit, BlockerState>(
                builder: (context, blockState) {
                  final isAdmin = blockState.isAdminElevated;
                  return Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: tokens.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: tokens.borderSubtle, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              isAdmin
                                  ? Icons.verified_user_outlined
                                  : Icons.admin_panel_settings_outlined,
                              size: 16,
                              color: isAdmin ? tokens.success : tokens.warning,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              isAdmin ? 'Admin Elevated' : 'Standard User',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAdmin
                              ? 'IFEO Lock, Services Guard & System Temp unlocked.'
                              : 'Elevate via UAC for IFEO Lock & Services Guard.',
                          style: TextStyle(
                            fontSize: 11,
                            color: tokens.textSecondary,
                          ),
                        ),
                        if (!isAdmin) ...<Widget>[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => context
                                  .read<BlockerCubit>()
                                  .requestAdminElevation(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: tokens.primary,
                                side: BorderSide(
                                  color: tokens.primary,
                                  width: 1,
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              child: const Text(
                                'Elevate (UAC)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeText,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? tokens.surfaceSubtle : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? tokens.primary : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: isSelected ? tokens.primary : tokens.textSecondary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? tokens.textPrimary : tokens.textSecondary,
                ),
              ),
            ),
            if (badgeText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: tokens.successSubtle,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badgeText!,
                  style: AppTheme.mono(
                    context,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: tokens.success,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
