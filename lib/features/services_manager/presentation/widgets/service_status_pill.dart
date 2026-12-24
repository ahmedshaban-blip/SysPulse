import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/windows_service.dart';

/// State chip. Pending states get a spinner so a slow stop never looks frozen.
class ServiceStatusPill extends StatelessWidget {
  const ServiceStatusPill({required this.service, super.key});

  final WindowsService service;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final (Color foreground, Color background) = switch (service.runState) {
      ServiceRunState.running => (tokens.success, tokens.successSubtle),
      ServiceRunState.paused => (tokens.info, tokens.infoSubtle),
      ServiceRunState.startPending ||
      ServiceRunState.stopPending ||
      ServiceRunState.pausedPending ||
      ServiceRunState.continuePending =>
        (tokens.warning, tokens.warningSubtle),
      _ => (tokens.textSecondary, tokens.surfaceSubtle),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: foreground.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (service.isPending)
            SizedBox(
              width: 8,
              height: 8,
              child: CircularProgressIndicator(
                  strokeWidth: 1.4, color: foreground),
            )
          else
            Container(
              width: 5,
              height: 5,
              decoration:
                  BoxDecoration(color: foreground, shape: BoxShape.circle),
            ),
          const SizedBox(width: 5),
          Text(
            service.stateLabel,
            style: AppTheme.mono(
              context,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
