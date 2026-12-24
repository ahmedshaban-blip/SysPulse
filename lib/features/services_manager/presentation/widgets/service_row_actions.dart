import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';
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
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;

    if (!canAct) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          Tooltip(
            message: service.protectionReason ?? strings.cannotControl,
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
                    strings.locked,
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
            label: strings.stop,
            icon: Icons.stop_rounded,
            onTap: () => onAction(ServiceActionKind.stop),
          ),
          const SizedBox(width: 6),
          ServiceActionButton(
            label: strings.restart,
            icon: Icons.restart_alt_rounded,
            onTap: () => onAction(ServiceActionKind.restart),
          ),
        ] else
          ServiceActionButton(
            label: strings.start,
            icon: Icons.play_arrow_rounded,
            filled: true,
            onTap: () => onAction(ServiceActionKind.start),
          ),
        ServiceOverflowMenu(service: service, onAction: onAction),
      ],
    );
  }
}
