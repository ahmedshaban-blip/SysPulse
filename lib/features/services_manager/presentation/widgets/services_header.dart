import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/services_manager_state.dart';

/// Title block and the elevation state for the whole screen.
class ServicesHeader extends StatelessWidget {
  const ServicesHeader({
    required this.state,
    required this.onRefresh,
    required this.onElevate,
    super.key,
  });

  final ServicesManagerState state;
  final VoidCallback onRefresh;
  final VoidCallback onElevate;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final bool elevated = state.isElevated;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'SYSTEM CATALOG · SERVICES',
                style: AppTheme.mono(
                  context,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.primary,
                ),
              ),
              const SizedBox(height: 5),
              Text('Services Manager', style: AppTheme.display(context, fontSize: 16)),
              const SizedBox(height: 3),
              Text(
                '${state.services.length} services · ${state.runningCount} running · '
                '${state.automaticCount} automatic · ${state.protectedCount} protected',
                style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
              ),
            ],
          ),
        ),
        Tooltip(
          message: elevated
              ? 'SysPulse is running with an elevated token.'
              : 'Windows blocks service changes without elevation.',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: elevated ? tokens.successSubtle : tokens.warningSubtle,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  elevated
                      ? Icons.verified_user_outlined
                      : Icons.admin_panel_settings_outlined,
                  size: 13,
                  color: elevated ? tokens.success : tokens.warning,
                ),
                const SizedBox(width: 6),
                Text(
                  elevated ? 'ADMIN ELEVATED' : 'STANDARD USER',
                  style: AppTheme.mono(
                    context,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: elevated ? tokens.success : tokens.warning,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (!elevated)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: onElevate,
              icon: const Icon(Icons.lock_open_rounded, size: 14),
              label: const Text('Elevate (UAC)', style: TextStyle(fontSize: 11.5)),
            ),
          ),
        OutlinedButton.icon(
          onPressed: state.isLoading ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 14),
          label: Text(
            state.isLoading ? 'Loading…' : 'Refresh',
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
