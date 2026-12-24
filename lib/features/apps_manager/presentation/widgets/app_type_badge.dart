import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../domain/entities/installed_app.dart';

/// APP / STORE / SYSTEM / CRITICAL chip. The colour is the warning: amber for
/// system components, red for the ones that can never be removed.
class AppTypeBadge extends StatelessWidget {
  const AppTypeBadge({required this.app, super.key});

  final InstalledApp app;

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final (String label, Color color, IconData icon) = switch (app.risk) {
      RemovalRisk.blocked => (
          strings.badgeCritical,
          tokens.error,
          Icons.gpp_bad_outlined
        ),
      RemovalRisk.system => (
          strings.badgeSystem,
          tokens.warning,
          Icons.shield_outlined
        ),
      _ when app.isStoreApp => (
          strings.badgeStore,
          tokens.info,
          Icons.grid_view_rounded
        ),
      _ => (strings.badgeApp, tokens.primary, Icons.apps_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 9, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.mono(
              context,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
