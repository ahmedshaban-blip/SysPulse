import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../settings/domain/entities/widget_layer_mode.dart';

/// The two places the floating widget can sit, offered where the widget is
/// actually shown: a short menu under the title bar's widget button.
///
/// It is not a second setting. It reads and writes the same stored value the
/// Settings screen owns, so the two surfaces can never disagree.
class WidgetModeChooser extends StatelessWidget {
  const WidgetModeChooser({
    super.key,
    required this.mode,
    required this.strings,
    required this.onPicked,
  });

  final WidgetLayerMode mode;
  final AppStrings strings;
  final ValueChanged<WidgetLayerMode> onPicked;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            child: Text(
              strings.widgetLayer,
              style: AppTheme.mono(
                context,
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: tokens.textSecondary,
              ),
            ),
          ),
          _ModeRow(
            icon: Icons.layers_outlined,
            title: strings.layerAlwaysOnTop,
            subtitle: strings.layerAlwaysOnTopHint,
            selected: mode == WidgetLayerMode.alwaysOnTop,
            onTap: () => onPicked(WidgetLayerMode.alwaysOnTop),
          ),
          _ModeRow(
            icon: Icons.desktop_windows_outlined,
            title: strings.layerDesktopOnly,
            subtitle: strings.layerDesktopOnlyHint,
            selected: mode == WidgetLayerMode.desktopOnly,
            onTap: () => onPicked(WidgetLayerMode.desktopOnly),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 2),
            child: Text(
              strings.widgetAppearsOnPick,
              style: TextStyle(fontSize: 10, color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final Color tint = selected ? tokens.primary : tokens.textSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? tokens.surface : Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: <Widget>[
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(icon, size: 15, color: tint),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, size: 16, color: tokens.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
