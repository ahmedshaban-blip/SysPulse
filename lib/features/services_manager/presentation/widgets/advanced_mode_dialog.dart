import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';

/// Explains what Advanced mode unlocks before it is switched on. It never
/// enables anything itself; it only answers yes or no.
Future<bool> showAdvancedModeDialog(BuildContext context) async {
  final QuvloxTokens tokens = context.quvlox;
  final bool? accepted = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final ServiceStrings strings =
          ServiceStrings.of(languageOf(dialogContext));
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(Icons.warning_amber_rounded, color: tokens.warning, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(strings.advancedTitle)),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.advancedUnlocks,
                style: TextStyle(
                    fontSize: 12.5, color: tokens.textPrimary, height: 1.45),
              ),
              const SizedBox(height: 10),
              Text(
                strings.advancedWarning,
                style: TextStyle(
                    fontSize: 12.5, color: tokens.textSecondary, height: 1.45),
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
            style: FilledButton.styleFrom(backgroundColor: tokens.warning),
            child: Text(strings.turnOnAdvanced),
          ),
        ],
      );
    },
  );
  return accepted ?? false;
}
