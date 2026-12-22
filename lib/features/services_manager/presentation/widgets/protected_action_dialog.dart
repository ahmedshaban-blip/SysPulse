import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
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
      return AlertDialog(
        title: Row(
          children: <Widget>[
            Icon(Icons.gpp_maybe_outlined, color: tokens.error, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text('$actionLabel ${service.displayName}?')),
          ],
        ),
        content: SizedBox(
          width: 430,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: tokens.errorSubtle,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  service.protectionReason ?? 'Windows marks this service as critical.',
                  style: TextStyle(fontSize: 12, color: tokens.error, height: 1.4),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Service: ${service.name} · ${service.logonLabel} · ${service.startupLabel}',
                style: AppTheme.mono(
                  context,
                  fontSize: 10.5,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'This changes how Windows itself runs. If the desktop or the '
                'network stops responding, reboot to restore the default state.',
                style: TextStyle(fontSize: 12, color: tokens.textSecondary, height: 1.45),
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
            style: FilledButton.styleFrom(backgroundColor: tokens.error),
            child: Text('$actionLabel anyway'),
          ),
        ],
      );
    },
  );
  return accepted ?? false;
}
