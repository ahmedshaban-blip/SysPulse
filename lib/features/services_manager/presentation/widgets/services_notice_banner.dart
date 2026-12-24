import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';

/// One line of context above the table: what is unlocked, and the Advanced mode
/// switch that decides whether protected services can be touched at all.
class ServicesNoticeBanner extends StatelessWidget {
  const ServicesNoticeBanner({
    required this.isElevated,
    required this.isAdvancedMode,
    required this.onToggleAdvancedMode,
    required this.onElevate,
    super.key,
  });

  final bool isElevated;
  final bool isAdvancedMode;
  final VoidCallback onToggleAdvancedMode;
  final VoidCallback onElevate;

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final Color background =
        isElevated ? tokens.infoSubtle : tokens.warningSubtle;
    final Color foreground = isElevated ? tokens.info : tokens.warning;

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: foreground.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            isElevated
                ? Icons.shield_outlined
                : Icons.admin_panel_settings_outlined,
            size: 14,
            color: foreground,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isElevated ? strings.elevatedBanner : strings.standardBanner,
              style: TextStyle(fontSize: 11.5, color: foreground),
            ),
          ),
          const SizedBox(width: 8),
          if (!isElevated)
            _PillButton(
                label: strings.elevateNow, color: foreground, onTap: onElevate)
          else
            _PillButton(
              label: isAdvancedMode ? strings.advancedOn : strings.advancedOff,
              color: foreground,
              filled: isAdvancedMode,
              onTap: onToggleAdvancedMode,
            ),
        ],
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.color,
    required this.onTap,
    this.filled = false,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: filled ? color.withValues(alpha: 0.22) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: color.withValues(alpha: 0.55)),
        ),
        child: Text(
          label,
          style: AppTheme.mono(
            context,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }
}
