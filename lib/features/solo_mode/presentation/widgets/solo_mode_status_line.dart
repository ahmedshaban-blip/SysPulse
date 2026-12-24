import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/solo_mode_state.dart';

/// What happened last, and the two counts that matter.
class SoloModeStatusLine extends StatelessWidget {
  const SoloModeStatusLine({required this.state, super.key});

  final SoloModeState state;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final String? message = state.statusMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          '${state.selectedCount} kept · ${state.frozenCount} frozen · '
          '${state.closedCount} closed',
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        if (message != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            message,
            style: TextStyle(fontSize: 12, height: 1.4, color: tokens.textPrimary),
          ),
        ],
      ],
    );
  }
}
