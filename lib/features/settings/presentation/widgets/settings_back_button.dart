import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';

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
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;
    return Tooltip(
      message: context.appStrings.backToDashboardHint,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          isRtl ? Icons.arrow_forward : Icons.arrow_back,
          size: 16,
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
