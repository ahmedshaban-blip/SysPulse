import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/win32_services_guard_service.dart';
import '../cubit/services_guard_cubit.dart';
import '../cubit/services_guard_state.dart';

class ServicesGuardView extends StatefulWidget {
  const ServicesGuardView({super.key});

  @override
  State<ServicesGuardView> createState() => _ServicesGuardViewState();
}

class _ServicesGuardViewState extends State<ServicesGuardView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ServicesGuardCubit>().refreshServices();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: BlocBuilder<ServicesGuardCubit, ServicesGuardState>(
        builder: (context, state) {
          final rows = state.filteredServices;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Toolbar
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 240,
                    child: TextField(
                      onChanged:
                          context.read<ServicesGuardCubit>().setSearchQuery,
                      decoration: const InputDecoration(
                        hintText: 'Search telemetry, updater, service...',
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ServiceFilterChip(
                    label:
                        'Telemetry & Updaters (${state.telemetryOrUpdaterCount})',
                    selected: state.filterMode ==
                        ServiceFilterMode.telemetryAndUpdaters,
                    onTap: () => context
                        .read<ServicesGuardCubit>()
                        .setFilterMode(ServiceFilterMode.telemetryAndUpdaters),
                  ),
                  const SizedBox(width: 6),
                  _ServiceFilterChip(
                    label: 'Running (${state.runningCount})',
                    selected:
                        state.filterMode == ServiceFilterMode.runningOnly,
                    onTap: () => context
                        .read<ServicesGuardCubit>()
                        .setFilterMode(ServiceFilterMode.runningOnly),
                  ),
                  const SizedBox(width: 6),
                  _ServiceFilterChip(
                    label: 'All Safe (${state.services.length})',
                    selected: state.filterMode == ServiceFilterMode.allSafe,
                    onTap: () => context
                        .read<ServicesGuardCubit>()
                        .setFilterMode(ServiceFilterMode.allSafe),
                  ),
                  const Spacer(),
                  if (!state.isAdminElevated)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilledButton.icon(
                        onPressed: () => context
                            .read<ServicesGuardCubit>()
                            .requestElevation(),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.warning,
                          foregroundColor: tokens.onPrimary,
                        ),
                        icon: const Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 16,
                        ),
                        label: const Text(
                          'Elevate (UAC) to Modify',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: state.isLoading
                        ? null
                        : () => context
                            .read<ServicesGuardCubit>()
                            .refreshServices(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      side: BorderSide(color: tokens.primary, width: 1),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(state.isLoading ? 'Loading...' : 'Refresh'),
                  ),
                ],
              ),
              if (state.statusMessage != null || state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: state.errorMessage != null
                          ? tokens.errorSubtle
                          : tokens.successSubtle,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: state.errorMessage != null
                            ? tokens.error
                            : tokens.success,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      state.errorMessage ?? state.statusMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: state.errorMessage != null
                            ? tokens.error
                            : tokens.success,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'CRITICAL WINDOWS KERNEL, NETWORK & SECURITY SERVICES ARE AUTOMATICALLY HIDDEN FOR SAFETY.',
                style: AppTheme.mono(
                  context,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: state.isLoading && rows.isEmpty
                    ? Center(
                        child: CircularProgressIndicator(color: tokens.primary),
                      )
                    : ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final entry = rows[idx];
                          final isBusy =
                              state.busyServiceName == entry.serviceName;
                          return _ServiceRow(entry: entry, isBusy: isBusy);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({required this.entry, required this.isBusy});

  final WindowsServiceEntry entry;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final (badgeLabel, badgeBg, badgeFg) = switch (entry.category) {
      ServiceGuardCategory.telemetry => (
          'TELEMETRY',
          tokens.errorSubtle,
          tokens.error,
        ),
      ServiceGuardCategory.updater => (
          'UPDATER',
          tokens.warningSubtle,
          tokens.warning,
        ),
      ServiceGuardCategory.optionalWindows => (
          'OPTIONAL',
          tokens.infoSubtle,
          tokens.info,
        ),
      ServiceGuardCategory.thirdParty => (
          '3RD-PARTY',
          tokens.surface,
          tokens.textSecondary,
        ),
    };

    final normalizedStart = switch (entry.startMode.toLowerCase()) {
      'auto' || 'automatic' => 'Auto',
      'disabled' => 'Disabled',
      _ => 'Manual',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: entry.isRunning ? tokens.success : tokens.disabledText,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        entry.displayName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        badgeLabel,
                        style: AppTheme.mono(
                          context,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: badgeFg,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${entry.serviceName} • ${entry.state}',
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Startup Type Selector (Manual / Disabled / Auto)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tokens.borderSubtle, width: 1),
            ),
            child: DropdownButton<String>(
              value: normalizedStart,
              underline: const SizedBox.shrink(),
              isDense: true,
              dropdownColor: tokens.surfaceElevated,
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'Manual', child: Text('Manual')),
                DropdownMenuItem(value: 'Disabled', child: Text('Disabled')),
                DropdownMenuItem(value: 'Auto', child: Text('Auto')),
              ],
              onChanged: isBusy
                  ? null
                  : (mode) {
                      if (mode != null && mode != normalizedStart) {
                        context
                            .read<ServicesGuardCubit>()
                            .changeStartMode(entry, mode);
                      }
                    },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: isBusy
                ? Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.primary,
                      ),
                    ),
                  )
                : OutlinedButton(
                    onPressed: () => context
                        .read<ServicesGuardCubit>()
                        .toggleRunState(entry),
                    style: OutlinedButton.styleFrom(
                      foregroundColor:
                          entry.isRunning ? tokens.accent : tokens.primary,
                      side: BorderSide(
                        color:
                            entry.isRunning ? tokens.accent : tokens.primary,
                        width: 1,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(
                      entry.isRunning ? 'Stop' : 'Start',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ServiceFilterChip extends StatelessWidget {
  const _ServiceFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? tokens.primary : tokens.surfaceSubtle,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? tokens.primary : tokens.borderSubtle,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? tokens.onPrimary : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}
