import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../l10n/service_strings.dart';
import '../../domain/entities/windows_service.dart';

/// Per-action confirmation for a protected service. Advanced mode only gets the
/// user this far; it never makes the action one click.
Future<bool> showProtectedActionDialog(
  BuildContext context, {
  required WindowsService service,
  required String actionLabel,
}) async {
  final QuvloxTokens tokens = context.quvlox;
  final bool? accepted = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final ServiceStrings strings =
          ServiceStrings.of(languageOf(dialogContext));
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(Icons.gpp_maybe_outlined, color: tokens.error, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                fillTemplate(strings.protectedTitle, <String, String>{
                  'action': actionLabel,
                  'name': service.displayName,
                }),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 430,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: tokens.errorSubtle,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  service.protectionReason ?? strings.protectedCritical,
                  style:
                      TextStyle(fontSize: 12, color: tokens.error, height: 1.4),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                fillTemplate(strings.protectedDetails, <String, String>{
                  'name': service.name,
                  'logon': service.logonLabel,
                  'startup': service.startupLabel,
                }),
                style: AppTheme.mono(
                  context,
                  fontSize: 10.5,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.protectedWarning,
                style: TextStyle(
                    fontSize: 12, color: tokens.textSecondary, height: 1.45),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: tokens.error),
            child: Text(
              fillTemplate(strings.anyway, <String, String>{
                'action': actionLabel,
              }),
            ),
          ),
        ],
      );
    },
  );
  return accepted ?? false;
}
