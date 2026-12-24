import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../cubit/solo_mode_state.dart';
import '../l10n/solo_mode_strings.dart';

/// What happened last, and the two counts that matter.
class SoloModeStatusLine extends StatelessWidget {
  const SoloModeStatusLine({
    required this.state,
    required this.strings,
    super.key,
  });

  final SoloModeState state;
  final SoloModeStrings strings;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final String? message = state.statusMessage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          fillTemplate(strings.countsLine, <String, String>{
            'kept': '${state.selectedCount}',
            'frozen': '${state.frozenCount}',
            'closed': '${state.closedCount}',
          }),
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        if (message != null) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            message,
            style:
                TextStyle(fontSize: 12, height: 1.4, color: tokens.textPrimary),
          ),
        ],
      ],
    );
  }
}
