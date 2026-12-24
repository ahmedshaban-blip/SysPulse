import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/update_action_outcome.dart';
import '../cubit/windows_update_state.dart';
import '../l10n/windows_update_strings.dart';

/// What the last Windows Update action actually did, in the card's own visual
/// language: a check for a full result, a warning for a partial one that names
/// what Windows refused, an error for a failure with its reason.
class WindowsUpdateResult extends StatelessWidget {
  const WindowsUpdateResult({required this.state, super.key});

  final WindowsUpdateState state;

  String _actionName(WindowsUpdateStrings strings) =>
      switch (state.lastAction) {
        UpdateActionKind.pause => strings.pause,
        UpdateActionKind.disable => strings.disable,
        UpdateActionKind.restore => strings.restore,
        UpdateActionKind.none => '',
      };

  @override
  Widget build(BuildContext context) {
    if (state.lastOutcome == UpdateOutcome.none) return const SizedBox.shrink();
    final QuvloxTokens tokens = context.quvlox;
    final WindowsUpdateStrings strings =
        WindowsUpdateStrings.of(languageOf(context));
    final (IconData icon, Color tint, Color fill) = switch (state.lastOutcome) {
      UpdateOutcome.success => (
          Icons.check_circle_outline,
          tokens.success,
          tokens.successSubtle,
        ),
      UpdateOutcome.partial => (
          Icons.error_outline,
          tokens.warning,
          tokens.warningSubtle,
        ),
      _ => (Icons.cancel_outlined, tokens.error, tokens.errorSubtle),
    };
    final String message = state.errorMessage ?? state.statusMessage ?? '';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: tint),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _actionName(strings),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tint,
                  ),
                ),
                if (message.isNotEmpty)
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: tokens.textPrimary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
