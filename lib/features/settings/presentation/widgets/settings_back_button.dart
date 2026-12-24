import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';

/// The way back to the dashboard. It pops the settings route; it never touches
/// the app's shutdown, because closing a screen is not closing SysPulse.
class SettingsBackButton extends StatelessWidget {
  const SettingsBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Tooltip(
      message: context.appStrings.backToDashboardTooltip,
      child: Material(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(Icons.arrow_back, size: 16, color: tokens.textPrimary),
          ),
        ),
      ),
    );
  }
}
