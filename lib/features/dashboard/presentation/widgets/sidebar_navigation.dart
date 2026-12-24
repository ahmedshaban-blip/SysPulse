import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_cubit.dart';
import '../../../focus_mode/presentation/cubit/focus_mode_state.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_state.dart'
    as overlay;
import '../../../solo_mode/presentation/cubit/solo_mode_cubit.dart';
import '../../../solo_mode/presentation/cubit/solo_mode_state.dart';
import 'sidebar_admin_card.dart';
import 'sidebar_nav_tile.dart';
import 'sidebar_section_label.dart';

/// Left rail: every dashboard surface, grouped by what it does.
class SidebarNavigation extends StatelessWidget {
  const SidebarNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final AppStrings strings = context.appStrings;

    return Container(
      width: 228,
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(right: BorderSide(color: tokens.borderSubtle)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: BlocBuilder<OverlayCubit, overlay.OverlayState>(
        builder: (BuildContext context, overlay.OverlayState state) {
          void select(overlay.DashboardTab tab) =>
              context.read<OverlayCubit>().selectTab(tab);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SidebarSectionLabel(label: strings.sectionCore),
              SidebarNavTile(
                icon: Icons.account_tree_outlined,
                label: strings.processMonitor,
                isSelected:
                    state.activeTab == overlay.DashboardTab.processMonitor,
                onTap: () => select(overlay.DashboardTab.processMonitor),
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.memory_rounded,
                label: strings.ramOptimizer,
                isSelected:
                    state.activeTab == overlay.DashboardTab.ramOptimizer,
                onTap: () => select(overlay.DashboardTab.ramOptimizer),
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.cleaning_services_outlined,
                label: strings.diskCleaner,
                isSelected: state.activeTab == overlay.DashboardTab.diskCleaner,
                onTap: () => select(overlay.DashboardTab.diskCleaner),
              ),
              const SizedBox(height: 12),
              SidebarSectionLabel(label: strings.sectionExecution),
              BlocBuilder<FocusModeCubit, FocusModeState>(
                builder: (BuildContext context, FocusModeState focusState) {
                  return SidebarNavTile(
                    icon: Icons.bolt_rounded,
                    label: strings.focusMode,
                    badgeText: focusState.isActive ? strings.onBadge : null,
                    isSelected:
                        state.activeTab == overlay.DashboardTab.focusMode,
                    onTap: () => select(overlay.DashboardTab.focusMode),
                  );
                },
              ),
              const SizedBox(height: 4),
              BlocBuilder<SoloModeCubit, SoloModeState>(
                bloc: sl<SoloModeCubit>(),
                builder: (BuildContext context, SoloModeState soloState) {
                  return SidebarNavTile(
                    icon: Icons.do_not_disturb_on_outlined,
                    label: strings.soloMode,
                    badgeText:
                        soloState.session.isActive ? strings.onBadge : null,
                    isSelected:
                        state.activeTab == overlay.DashboardTab.soloMode,
                    onTap: () => select(overlay.DashboardTab.soloMode),
                  );
                },
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.block_flipped,
                label: strings.appBlocker,
                isSelected: state.activeTab == overlay.DashboardTab.appBlocker,
                onTap: () => select(overlay.DashboardTab.appBlocker),
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.lan_outlined,
                label: strings.portMonitor,
                isSelected: state.activeTab == overlay.DashboardTab.portMonitor,
                onTap: () => select(overlay.DashboardTab.portMonitor),
              ),
              const SizedBox(height: 12),
              SidebarSectionLabel(label: strings.sectionCatalog),
              SidebarNavTile(
                icon: Icons.apps_rounded,
                label: strings.appsManager,
                isSelected: state.activeTab == overlay.DashboardTab.appsManager,
                onTap: () => select(overlay.DashboardTab.appsManager),
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.miscellaneous_services_outlined,
                label: strings.servicesManager,
                isSelected:
                    state.activeTab == overlay.DashboardTab.servicesManager,
                onTap: () => select(overlay.DashboardTab.servicesManager),
              ),
              const SizedBox(height: 4),
              SidebarNavTile(
                icon: Icons.system_update_alt_rounded,
                label: strings.windowsUpdate,
                isSelected:
                    state.activeTab == overlay.DashboardTab.windowsUpdate,
                onTap: () => select(overlay.DashboardTab.windowsUpdate),
              ),
              const Spacer(),
              const SidebarAdminCard(),
            ],
          );
        },
      ),
    );
  }
}
