import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/app_language.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_choice_tile.dart';
import 'settings_toggle_tile.dart';
import 'settings_startup_status_row.dart';
import 'settings_update_check_row.dart';

/// General: how SysPulse starts, and the two choices that change the app's
/// whole surface (language and theme).
class SettingsGeneralSection extends StatelessWidget {
  const SettingsGeneralSection({
    super.key,
    required this.state,
    required this.strings,
  });

  final SettingsState state;
  final SettingsStrings strings;

  @override
  Widget build(BuildContext context) {
    final SettingsCubit cubit = context.read<SettingsCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SettingsToggleTile(
          label: strings.startWithWindows,
          value: state.general.launchWithWindows,
          onChanged: cubit.setLaunchWithWindows,
        ),
        SettingsStartupStatusRow(strings: strings),
        SettingsToggleTile(
          label: strings.startMinimized,
          value: state.general.startMinimized,
          onChanged: cubit.setStartMinimized,
        ),
        SettingsToggleTile(
          label: strings.singleInstance,
          value: state.general.singleInstance,
          onChanged: cubit.setSingleInstance,
        ),
        SettingsToggleTile(
          label: strings.checkForUpdates,
          value: state.general.checkForUpdates,
          onChanged: cubit.setCheckForUpdates,
        ),
        const SizedBox(height: 4),
        SettingsUpdateCheckRow(strings: strings),
        const Divider(height: 24),
        SettingsChoiceTile<AppLanguage>(
          label: strings.language,
          value: state.general.language,
          choices: <SettingsChoice<AppLanguage>>[
            SettingsChoice<AppLanguage>(
              value: AppLanguage.english,
              label: strings.english,
            ),
            SettingsChoice<AppLanguage>(
              value: AppLanguage.arabic,
              label: strings.arabic,
            ),
          ],
          onSelected: cubit.setLanguage,
        ),
        SettingsChoiceTile<ThemeMode>(
          label: strings.theme,
          value: state.general.themeMode,
          choices: <SettingsChoice<ThemeMode>>[
            SettingsChoice<ThemeMode>(
              value: ThemeMode.dark,
              label: strings.themeDark,
            ),
            SettingsChoice<ThemeMode>(
              value: ThemeMode.light,
              label: strings.themeLight,
            ),
            SettingsChoice<ThemeMode>(
              value: ThemeMode.system,
              label: strings.themeSystem,
            ),
          ],
          onSelected: cubit.setThemeMode,
        ),
      ],
    );
  }
}
