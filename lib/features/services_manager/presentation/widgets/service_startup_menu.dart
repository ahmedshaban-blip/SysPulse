import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/app_theme.dart';
import '../l10n/service_strings.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';

/// One choice in the startup-type menu.
class StartupChoice {
  const StartupChoice(this.type, this.delayed);

  final ServiceStartType type;
  final bool delayed;

  String get label => WindowsService.describeStartup(type, delayed);
}

/// The startup type cell. It is the control, not a label: clicking it opens
/// Automatic / Automatic (Delayed) / Manual / Disabled.
class ServiceStartupMenu extends StatelessWidget {
  const ServiceStartupMenu({
    required this.service,
    required this.enabled,
    required this.onSelected,
    super.key,
  });

  final WindowsService service;
  final bool enabled;
  final void Function(StartupChoice choice) onSelected;

  static const List<StartupChoice> choices = <StartupChoice>[
    StartupChoice(ServiceStartType.automatic, false),
    StartupChoice(ServiceStartType.automatic, true),
    StartupChoice(ServiceStartType.manual, false),
    StartupChoice(ServiceStartType.disabled, false),
  ];

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final bool known = service.startType != ServiceStartType.unknown;
    final Color color = known
        ? (service.startType == ServiceStartType.automatic
            ? tokens.info
            : tokens.textSecondary)
        : tokens.textSecondary;

    return PopupMenuButton<StartupChoice>(
      enabled: enabled,
      tooltip: strings.changeStartupType,
      onSelected: onSelected,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<StartupChoice>>[
        for (final StartupChoice choice in choices)
          PopupMenuItem<StartupChoice>(
            value: choice,
            child: Text(
              choice.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: choice.type == service.startType &&
                        choice.delayed == service.delayedAutoStart
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  known ? service.startupLabel : strings.elevationNeeded,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(context, fontSize: 10.5, color: color),
                ),
              ),
              if (enabled) ...<Widget>[
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded,
                    size: 13, color: tokens.textSecondary),
              ],
            ],
          ),
          // A service can be Disabled and still running: the start type only
          // decides what happens next time. Saying so stops the row looking
          // like a bug.
          if (known &&
              service.startType == ServiceStartType.disabled &&
              service.runState == ServiceRunState.running)
            Text(
              strings.disabledUntilStop,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 9.5, color: tokens.warning),
            ),
        ],
      ),
    );
  }
}

/// Kept next to the menu so callers do not re-derive the action kind.
const ServiceActionKind startupActionKind = ServiceActionKind.startupType;
