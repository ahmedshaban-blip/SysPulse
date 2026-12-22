import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/quvlox_tokens.dart';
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
    final QuvloxTokens tokens = context.quvlox;
    return PopupMenuButton<String>(
      tooltip: 'More actions',
      icon: Icon(Icons.more_horiz_rounded, size: 15, color: tokens.textSecondary),
      padding: EdgeInsets.zero,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        if (onAction != null) ...<PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            value: 'start',
            child: Text('Start', style: TextStyle(fontSize: 12)),
          ),
          const PopupMenuItem<String>(
            value: 'stop',
            child: Text('Stop', style: TextStyle(fontSize: 12)),
          ),
          const PopupMenuItem<String>(
            value: 'restart',
            child: Text('Restart', style: TextStyle(fontSize: 12)),
          ),
          const PopupMenuDivider(),
        ],
        const PopupMenuItem<String>(
          value: 'copy',
          child: Text('Copy service name', style: TextStyle(fontSize: 12)),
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
