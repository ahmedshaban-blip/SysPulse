import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';
import 'service_action_button.dart';
import 'service_overflow_menu.dart';

/// Stop / Restart / Start plus the overflow menu for one row. A protected
/// service with Advanced mode off gets a locked chip instead of buttons.
class ServiceRowActions extends StatelessWidget {
  const ServiceRowActions({
    required this.service,
    required this.canAct,
    required this.busy,
    required this.onAction,
    super.key,
  });

  final WindowsService service;
  final bool canAct;
  final bool busy;
  final void Function(ServiceActionKind kind) onAction;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;

    if (!canAct) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          Tooltip(
            message: service.protectionReason ??
                'SysPulse cannot control this service.',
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
                    'Locked',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          ServiceOverflowMenu(service: service),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        if (busy)
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 1.6),
          )
        else if (service.isRunning) ...<Widget>[
          ServiceActionButton(
            label: 'Stop',
            icon: Icons.stop_rounded,
            onTap: () => onAction(ServiceActionKind.stop),
          ),
          const SizedBox(width: 6),
          ServiceActionButton(
            label: 'Restart',
            icon: Icons.restart_alt_rounded,
            onTap: () => onAction(ServiceActionKind.restart),
          ),
        ] else
          ServiceActionButton(
            label: 'Start',
            icon: Icons.play_arrow_rounded,
            filled: true,
            onTap: () => onAction(ServiceActionKind.start),
          ),
        ServiceOverflowMenu(service: service, onAction: onAction),
      ],
    );
  }
}
