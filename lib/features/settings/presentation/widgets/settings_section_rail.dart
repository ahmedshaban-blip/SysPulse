import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../pages/settings_section.dart';
import 'settings_section_tile.dart';

/// The left rail: one tappable title per settings group.
class SettingsSectionRail extends StatelessWidget {
  const SettingsSectionRail({
    super.key,
    required this.titles,
    required this.selected,
    required this.onSelect,
  });

  /// Six titles, in [SettingsSection] order.
  final List<String> titles;
  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Container(
      width: 190,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(right: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final SettingsSection section
              in SettingsSection.values) ...<Widget>[
            SettingsSectionTile(
              title: titles[section.index],
              isSelected: section == selected,
              onTap: () => onSelect(section),
            ),
            const SizedBox(height: 4),
          ],
        ],
      ),
    );
  }
}
