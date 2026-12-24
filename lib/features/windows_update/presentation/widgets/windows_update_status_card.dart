import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/update_action_outcome.dart';
import '../../domain/entities/windows_update_level.dart';
import '../../domain/update_date_format.dart';
import '../cubit/windows_update_state.dart';
import '../l10n/windows_update_strings.dart';
import 'windows_update_result.dart';

/// What is in effect right now, said plainly, plus the two copy lines that
/// explain the levels before anyone presses a button.
class WindowsUpdateStatusCard extends StatelessWidget {
  const WindowsUpdateStatusCard({required this.state, super.key});

  final WindowsUpdateState state;

  String _levelLine(WindowsUpdateStrings strings) => switch (state.level) {
        WindowsUpdateLevel.active => strings.activeLine,
        WindowsUpdateLevel.paused => fillTemplate(
            strings.pausedLine,
            <String, String>{
              'date': formatUpdateDate(state.pausedUntil!),
            },
          ),
        WindowsUpdateLevel.servicesPartiallyDisabled => fillTemplate(
            strings.partialLine,
            <String, String>{
              'changed':
                  '${state.stillEnabled.isEmpty ? 0 : 5 - state.stillEnabled.length}',
              'total': '5',
              'names': state.stillEnabled.join(', '),
            },
          ),
        WindowsUpdateLevel.servicesDisabled => fillTemplate(
            strings.disabledLine,
            <String, String>{
              'date': formatUpdateDate(state.disabledSince ?? DateTime.now()),
            },
          ),
      };

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final WindowsUpdateStrings strings =
        WindowsUpdateStrings.of(languageOf(context));
    final String? status = state.statusMessage;
    final String? error = state.errorMessage;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _levelLine(strings),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _Note(text: strings.pauseCopy, tokens: tokens),
          const SizedBox(height: 6),
          _Note(text: strings.disableCopy, tokens: tokens),
          const SizedBox(height: 6),
          _Note(text: strings.protectedNotice, tokens: tokens),
          for (final String path in state.keyBackups)
            _Note(
              text: fillTemplate(strings.keyBackupNote, <String, String>{
                'path': path,
              }),
              tokens: tokens,
            ),
          if (!state.isElevated) ...<Widget>[
            const SizedBox(height: 8),
            _Note(
              text: strings.adminNeeded,
              tokens: tokens,
              color: tokens.warning,
            ),
          ],
          if (state.lastOutcome != UpdateOutcome.none)
            WindowsUpdateResult(state: state)
          else ...<Widget>[
            if (status != null) ...<Widget>[
              const SizedBox(height: 8),
              _Note(text: status, tokens: tokens),
            ],
            if (error != null) ...<Widget>[
              const SizedBox(height: 6),
              _Note(text: error, tokens: tokens, color: tokens.warning),
            ],
          ],
        ],
      ),
    );
  }
}

/// One small paragraph in the card's own voice.
class _Note extends StatelessWidget {
  const _Note({required this.text, required this.tokens, this.color});

  final String text;
  final QuvloxTokens tokens;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        height: 1.45,
        color: color ?? tokens.textSecondary,
      ),
    );
  }
}
