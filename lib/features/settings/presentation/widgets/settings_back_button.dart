import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/widgets/directional_arrow.dart';

/// The way back to the dashboard, spelled out: an arrow alone was too easy to
/// miss on a screen that covers the window. It pops the settings route and
/// never touches the app's shutdown, because closing a screen is not closing
/// SysPulse.
class SettingsBackButton extends StatelessWidget {
  const SettingsBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Tooltip(
      message: context.appStrings.backToDashboardHint,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: DirectionalArrow(
          color: tokens.textPrimary,
          size: 16,
          pointsForward: false,
        ),
        label: Text(context.appStrings.backToDashboard),
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.textPrimary,
          backgroundColor: tokens.surfaceElevated,
          side: BorderSide(color: tokens.borderSubtle),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }
}
