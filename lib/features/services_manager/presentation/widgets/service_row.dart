import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';
import 'service_row_actions.dart';
import 'service_startup_menu.dart';
import 'service_status_pill.dart';
import 'service_table_layout.dart';

/// One table row: name, status, startup type, logon account, PID, actions.
class ServiceRow extends StatelessWidget {
  const ServiceRow({
    required this.service,
    required this.canAct,
    required this.busy,
    required this.onAction,
    required this.onStartupChoice,
    super.key,
  });

  final WindowsService service;
  final bool canAct;
  final bool busy;
  final void Function(ServiceActionKind kind) onAction;
  final void Function(StartupChoice choice) onStartupChoice;

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;

    return Container(
      height: ServiceTableLayout.rowHeight,
      padding: ServiceTableLayout.horizontalPadding,
      decoration: BoxDecoration(
        color: service.isProtected
            ? tokens.errorSubtle.withValues(alpha: 0.16)
            : Colors.transparent,
        border: Border(
          bottom: BorderSide(color: tokens.borderSubtle.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  service.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  service.isProtected
                      ? '${service.name} · ${strings.locked.toLowerCase()}'
                      : service.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(
                    context,
                    fontSize: 10,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.status,
            child: Align(
              alignment: Alignment.centerLeft,
              child: ServiceStatusPill(service: service),
            ),
          ),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.startup,
            child: ServiceStartupMenu(
              service: service,
              enabled: canAct && !busy,
              onSelected: onStartupChoice,
            ),
          ),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.logon,
            child: Text(
              service.logonLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                context,
                fontSize: 10.5,
                color: tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.pid,
            child: Text(
              service.processId == 0 ? '—' : '${service.processId}',
              style: AppTheme.mono(
                context,
                fontSize: 11,
                color: tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.actions,
            child: ServiceRowActions(
              service: service,
              canAct: canAct,
              busy: busy,
              onAction: onAction,
            ),
          ),
        ],
      ),
    );
  }
}
