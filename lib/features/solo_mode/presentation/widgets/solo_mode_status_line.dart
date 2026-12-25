import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../domain/entities/solo_group.dart';
import '../../domain/entities/solo_session.dart';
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

  /// Apps Start would touch: not kept by either list, not protected.
  int _affected(List<SoloGroup> groups, SoloSession session) {
    return groups
        .where((SoloGroup g) =>
            !g.isProtected &&
            !session.selected.contains(g.executableName) &&
            !session.allowList.contains(g.executableName))
        .length;
  }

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
        if (!state.session.isActive && state.groups.isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          // The counters above are what has happened, which is nothing before
          // Start. This line is what Start would do, so a fresh session does
          // not read as broken.
          Text(
            fillTemplate(strings.planLine, <String, String>{
              'n': '${_affected(state.groups, state.session)}',
              'kept': '${state.selectedCount}',
            }),
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ],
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
