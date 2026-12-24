import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/solo_mode_strings.dart';

/// Names exactly what Close will end before anything is ended.
Future<bool> showSoloCloseConfirmDialog(
  BuildContext context,
  Map<String, List<int>> plan,
) async {
  final QuvloxTokens tokens = context.quvlox;
  final int processes =
      plan.values.fold(0, (int sum, List<int> pids) => sum + pids.length);
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      final SoloModeStrings strings =
          SoloModeStrings.of(languageOf(dialogContext));
      return AlertDialog(
        title: Text(strings.closeDialogTitle),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                fillTemplate(strings.closeDialogBody, <String, String>{
                  'apps': '${plan.length}',
                  'processes': '$processes',
                }),
                style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final MapEntry<String, List<int>> entry
                          in plan.entries)
                        Text(
                          '${entry.key}  (${entry.value.length})',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.closeDialogCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.closeDialogConfirm),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
