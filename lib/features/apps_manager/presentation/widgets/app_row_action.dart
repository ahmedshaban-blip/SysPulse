import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../domain/entities/installed_app.dart';

/// The single action a row offers: Uninstall, Remove for system components, or
/// a locked chip for the ones that are never removable.
class AppRowAction extends StatelessWidget {
  const AppRowAction({
    required this.app,
    required this.busy,
    required this.onPressed,
    super.key,
  });

  final InstalledApp app;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;

    if (!app.canRemove) {
      return Tooltip(
        message: app.blockReason ?? strings.protectedTooltip,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.lock_outline_rounded,
                  size: 11, color: tokens.textSecondary),
              const SizedBox(width: 4),
              Text(
                strings.protectedBadge,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (busy) {
      return const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(strokeWidth: 1.6),
      );
    }

    final bool destructive = app.needsTypedConfirmation;
    final Color color = destructive ? tokens.accent : tokens.primary;
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              destructive
                  ? Icons.gpp_maybe_outlined
                  : Icons.delete_outline_rounded,
              size: 11,
              color: color,
            ),
            const SizedBox(width: 4),
            Text(
              destructive ? strings.remove : strings.uninstall,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
