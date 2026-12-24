import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// Names exactly what Close will end before anything is ended.
Future<bool> showSoloCloseConfirmDialog(
  BuildContext context,
  Map<String, List<int>> plan,
) async {
  final QuvloxTokens tokens = context.quvlox;
  final int processes = plan.values
      .fold(0, (int sum, List<int> pids) => sum + pids.length);
  final bool? confirmed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => AlertDialog(
      title: const Text('Close these apps?'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${plan.length} apps, $processes processes will be closed. '
              'Closing an app cannot be undone.',
              style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    for (final MapEntry<String, List<int>> entry in plan.entries)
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Close them'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
