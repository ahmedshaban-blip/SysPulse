import 'package:flutter/material.dart';

import '../theme/quvlox_tokens.dart';

/// Result of the last action, or the reason it was refused. Shared by the
/// managers so both screens report in the same voice.
class ActionFeedbackBar extends StatelessWidget {
  const ActionFeedbackBar({
    required this.statusMessage,
    required this.errorMessage,
    required this.onDismiss,
    this.loadError,
    super.key,
  });

  final String? statusMessage;
  final String? errorMessage;
  final String? loadError;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final String? message = errorMessage ?? loadError ?? statusMessage;
    if (message == null) return const SizedBox.shrink();
    final bool isError = errorMessage != null || loadError != null;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isError ? tokens.errorSubtle : tokens.successSubtle,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color:
              (isError ? tokens.error : tokens.success).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            size: 15,
            color: isError ? tokens.error : tokens.success,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 11.5,
                color: isError ? tokens.error : tokens.success,
              ),
            ),
          ),
          InkWell(
            onTap: onDismiss,
            child: Icon(Icons.close_rounded,
                size: 14, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}
