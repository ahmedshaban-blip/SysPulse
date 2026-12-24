import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/service_strings.dart';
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
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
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
                strings.breadcrumb,
                style: AppTheme.mono(
                  context,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: tokens.primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(strings.title,
                  style: AppTheme.display(context, fontSize: 16)),
              const SizedBox(height: 3),
              Text(
                fillTemplate(strings.summary, <String, String>{
                  'total': '${state.services.length}',
                  'running': '${state.runningCount}',
                  'automatic': '${state.automaticCount}',
                  'protected': '${state.protectedCount}',
                }),
                style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
              ),
            ],
          ),
        ),
        Tooltip(
          message: elevated ? strings.elevatedHint : strings.standardHint,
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
                  elevated ? strings.adminElevated : strings.standardUser,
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
              label: Text(strings.elevateUac,
                  style: const TextStyle(fontSize: 11.5)),
            ),
          ),
        OutlinedButton.icon(
          onPressed: state.isLoading ? null : onRefresh,
          icon: const Icon(Icons.refresh_rounded, size: 14),
          label: Text(
            state.isLoading ? strings.loading : strings.refresh,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
