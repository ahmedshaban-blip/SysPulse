import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/app_theme.dart';
import '../l10n/port_strings.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/win32_port_monitor_service.dart';
import '../cubit/port_monitor_cubit.dart';
import '../cubit/port_monitor_state.dart';

class PortMonitorView extends StatefulWidget {
  const PortMonitorView({super.key});

  @override
  State<PortMonitorView> createState() => _PortMonitorViewState();
}

class _PortMonitorViewState extends State<PortMonitorView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PortMonitorCubit>().refreshPorts();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final PortStrings strings = PortStrings.of(languageOf(context));

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: BlocBuilder<PortMonitorCubit, PortMonitorState>(
        builder: (context, state) {
          final rows = state.filteredConnections;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 260,
                    child: TextField(
                      onChanged:
                          context.read<PortMonitorCubit>().setSearchQuery,
                      decoration: InputDecoration(
                        hintText: strings.searchHint,
                        prefixIcon: Icon(Icons.search_rounded, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _PortFilterChip(
                    label: fillTemplate(strings.listeningTab, <String, String>{
                      'n': '${state.listeningCount}',
                    }),
                    selected:
                        state.filterMode == PortFilterMode.devAndListening,
                    onTap: () => context
                        .read<PortMonitorCubit>()
                        .setFilterMode(PortFilterMode.devAndListening),
                  ),
                  const SizedBox(width: 6),
                  _PortFilterChip(
                    label: fillTemplate(strings.activeTab, <String, String>{
                      'n': '${state.establishedCount}',
                    }),
                    selected:
                        state.filterMode == PortFilterMode.establishedNetwork,
                    onTap: () => context
                        .read<PortMonitorCubit>()
                        .setFilterMode(PortFilterMode.establishedNetwork),
                  ),
                  const SizedBox(width: 6),
                  _PortFilterChip(
                    label: fillTemplate(strings.allTab, <String, String>{
                      'n': '${state.connections.length}',
                    }),
                    selected: state.filterMode == PortFilterMode.all,
                    onTap: () => context
                        .read<PortMonitorCubit>()
                        .setFilterMode(PortFilterMode.all),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: state.isLoading
                        ? null
                        : () => context.read<PortMonitorCubit>().refreshPorts(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      side: BorderSide(color: tokens.primary, width: 1),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: Text(
                        state.isLoading ? strings.scanning : strings.refresh),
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
              // Table Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.borderSubtle, width: 1),
                ),
                child: Row(
                  children: <Widget>[
                    SizedBox(
                      width: 108,
                      child: Text(
                        strings.portProto,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        strings.processColumn,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        strings.remoteEndpoint,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      child: Text(
                        strings.state,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 96),
                  ],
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
                        itemBuilder: (context, idx) =>
                            _PortRow(entry: rows[idx]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.entry});
  final PortConnectionEntry entry;

  @override
  Widget build(BuildContext context) {
    final tokens = context.quvlox;
    final PortStrings strings = PortStrings.of(languageOf(context));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: entry.isCommonDevPort && entry.isListening
              ? tokens.primary
              : tokens.borderSubtle,
          width: 1,
        ),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 108,
            child: Row(
              children: <Widget>[
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: entry.isCommonDevPort
                        ? tokens.successSubtle
                        : tokens.surface,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    ':${entry.localPort}',
                    style: AppTheme.mono(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: entry.isCommonDevPort
                          ? tokens.success
                          : tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  entry.protocol,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 3,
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
                    if (entry.isCommonDevPort && entry.isListening) ...<Widget>[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.infoSubtle,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          strings.devPort,
                          style: AppTheme.mono(
                            context,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: tokens.info,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  fillTemplate(strings.appAndPid, <String, String>{
                    'app': entry.executableName,
                    'pid': '${entry.pid}',
                  }),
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
          Expanded(
            flex: 2,
            child: Text(
              entry.remoteAddress,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                context,
                fontSize: 11,
                color: tokens.textSecondary,
              ),
            ),
          ),
          SizedBox(
            width: 100,
            child: Text(
              entry.state,
              style: AppTheme.mono(
                context,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: entry.isListening
                    ? tokens.primary
                    : (entry.isEstablished
                        ? tokens.success
                        : tokens.textSecondary),
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: entry.isProtected
                ? Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      strings.protected,
                      style: TextStyle(
                        fontSize: 11,
                        color: tokens.disabledText,
                      ),
                    ),
                  )
                : Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () =>
                          context.read<PortMonitorCubit>().killPortOwner(entry),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.accent,
                        foregroundColor: tokens.onAccent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        minimumSize: const Size(74, 28),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: Text(
                        strings.killPid,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PortFilterChip extends StatelessWidget {
  const _PortFilterChip({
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
