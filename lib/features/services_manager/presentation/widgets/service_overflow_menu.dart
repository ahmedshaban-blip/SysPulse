import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';

/// Overflow menu: the same actions as the row buttons plus copying the internal
/// name, which is what people paste into scripts and `sc` commands.
class ServiceOverflowMenu extends StatelessWidget {
  const ServiceOverflowMenu({required this.service, this.onAction, super.key});

  final WindowsService service;
  final void Function(ServiceActionKind kind)? onAction;

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    return PopupMenuButton<String>(
      tooltip: strings.moreActions,
      icon:
          Icon(Icons.more_horiz_rounded, size: 15, color: tokens.textSecondary),
      padding: EdgeInsets.zero,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        if (onAction != null) ...<PopupMenuEntry<String>>[
          PopupMenuItem<String>(
            value: 'start',
            child: Text(strings.start, style: const TextStyle(fontSize: 12)),
          ),
          PopupMenuItem<String>(
            value: 'stop',
            child: Text(strings.stop, style: const TextStyle(fontSize: 12)),
          ),
          PopupMenuItem<String>(
            value: 'restart',
            child: Text(strings.restart, style: const TextStyle(fontSize: 12)),
          ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem<String>(
          value: 'copy',
          child: Text(strings.copyName, style: const TextStyle(fontSize: 12)),
        ),
      ],
      onSelected: (String value) {
        switch (value) {
          case 'start':
            onAction?.call(ServiceActionKind.start);
            break;
          case 'stop':
            onAction?.call(ServiceActionKind.stop);
            break;
          case 'restart':
            onAction?.call(ServiceActionKind.restart);
            break;
          case 'copy':
            Clipboard.setData(ClipboardData(text: service.name));
            break;
        }
      },
    );
  }
}
