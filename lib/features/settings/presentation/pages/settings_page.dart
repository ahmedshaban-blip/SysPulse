import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import '../widgets/settings_advanced_section.dart';
import '../widgets/settings_data_section.dart';
import '../widgets/settings_general_section.dart';
import '../widgets/settings_monitoring_section.dart';
import '../widgets/settings_notifications_section.dart';
import '../widgets/settings_safety_section.dart';
import '../widgets/settings_section_rail.dart';
import '../widgets/settings_status_banner.dart';
import 'settings_section.dart';

/// The settings surface: six groups on the left, one open at a time on the
/// right. It lives inside the dashboard shell, so the sidebar and the title bar
/// stay where they are and there is nothing to go "back" from; Esc is handled
/// by the shell, which returns to the tab the user came from.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SettingsSection _selected = SettingsSection.general;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (BuildContext context, SettingsState state) {
        final SettingsStrings strings = SettingsStrings.of(
          state.general.language,
        );
        // The messages the cubit composes follow the chosen language.
        context.read<SettingsCubit>().setStrings(strings);
        final List<String> titles = <String>[
          strings.general,
          strings.monitoring,
          strings.safety,
          strings.notifications,
          strings.data,
          strings.advanced,
        ];
        final QuvloxTokens tokens = context.quvlox;
        return Material(
          color: tokens.background,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SettingsSectionRail(
              titles: titles,
              selected: _selected,
              onSelect: (SettingsSection section) =>
                  setState(() => _selected = section),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      strings.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SettingsStatusBanner(message: state.statusMessage),
                    Text(
                      titles[_selected.index],
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: SingleChildScrollView(
                        child: _body(state, strings),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ],
          ),
        );
      },
    );
  }

  Widget _body(SettingsState state, SettingsStrings strings) {
    switch (_selected) {
      case SettingsSection.general:
        return SettingsGeneralSection(state: state, strings: strings);
      case SettingsSection.monitoring:
        return SettingsMonitoringSection(state: state, strings: strings);
      case SettingsSection.safety:
        return SettingsSafetySection(state: state, strings: strings);
      case SettingsSection.notifications:
        return SettingsNotificationsSection(state: state, strings: strings);
      case SettingsSection.data:
        return SettingsDataSection(state: state, strings: strings);
      case SettingsSection.advanced:
        return SettingsAdvancedSection(state: state, strings: strings);
    }
  }
}
