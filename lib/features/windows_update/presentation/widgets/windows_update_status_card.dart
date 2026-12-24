import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/windows_update_level.dart';
import '../../domain/update_date_format.dart';
import '../cubit/windows_update_cubit.dart';
import '../cubit/windows_update_state.dart';
import 'windows_update_copy.dart';

/// What is in effect right now, said plainly, plus the two copy lines that
/// explain the levels before anyone presses a button.
class WindowsUpdateStatusCard extends StatelessWidget {
  const WindowsUpdateStatusCard({required this.state, super.key});

  final WindowsUpdateState state;

  String get _levelLine => switch (state.level) {
        WindowsUpdateLevel.active => 'Windows Update is active.',
        WindowsUpdateLevel.paused =>
          'Windows Update is paused until ${formatUpdateDate(state.pausedUntil!)}.',
        WindowsUpdateLevel.servicesDisabled =>
          'Windows Update services are disabled since '
              '${formatUpdateDate(state.disabledSince ?? DateTime.now())}.',
      };

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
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
            _levelLine,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _Note(text: pauseCopyLine, tokens: tokens),
          const SizedBox(height: 6),
          _Note(text: disableCopyLine, tokens: tokens),
          if (!state.isElevated) ...<Widget>[
            const SizedBox(height: 8),
            _Note(
              text: WindowsUpdateCubit.adminNeeded,
              tokens: tokens,
              color: tokens.warning,
            ),
          ],
          if (status != null) ...<Widget>[
            const SizedBox(height: 8),
            _Note(text: status, tokens: tokens),
          ],
          if (error != null) ...<Widget>[
            const SizedBox(height: 6),
            _Note(text: error, tokens: tokens, color: tokens.warning),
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
