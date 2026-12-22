import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// Explains what Advanced mode unlocks before it is switched on. It never
/// enables anything itself; it only answers yes or no.
Future<bool> showAdvancedModeDialog(BuildContext context) async {
  final QuvloxTokens tokens = context.quvlox;
  final bool? accepted = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(Icons.warning_amber_rounded, color: tokens.warning, size: 20),
            const SizedBox(width: 8),
            const Expanded(child: Text('Turn on Advanced mode?')),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Advanced mode unlocks stop, restart and startup-type changes for '
                'the services Windows marks as protected: the RPC broker, the '
                'Defender stack, the servicing chain.',
                style: TextStyle(fontSize: 12.5, color: tokens.textPrimary, height: 1.45),
              ),
              const SizedBox(height: 10),
              Text(
                'Stopping one of them can freeze the desktop, drop the network, or '
                'force a reboot. SysPulse still asks for confirmation on every '
                'protected action, and turning Advanced mode off locks them again.',
                style: TextStyle(fontSize: 12.5, color: tokens.textSecondary, height: 1.45),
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
            style: FilledButton.styleFrom(backgroundColor: tokens.warning),
            child: const Text('Turn on Advanced mode'),
          ),
        ],
      );
    },
  );
  return accepted ?? false;
}
