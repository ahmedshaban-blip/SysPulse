import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_quiet_hours_row.dart';
import 'settings_toggle_tile.dart';

/// Notifications: the heavy-app alert, the daily summary, and the quiet window
/// that only means anything while it is switched on.
class SettingsNotificationsSection extends StatelessWidget {
  const SettingsNotificationsSection({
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
          label: strings.alertOnHeavyApp,
          value: state.notifications.alertOnHeavyApp,
          onChanged: cubit.setAlertOnHeavyApp,
        ),
        SettingsToggleTile(
          label: strings.dailySummary,
          value: state.notifications.dailySummary,
          onChanged: cubit.setDailySummary,
        ),
        SettingsToggleTile(
          label: strings.quietHours,
          value: state.notifications.quietHoursEnabled,
          onChanged: (bool value) => cubit.setQuietHours(
            enabled: value,
            startMinutes: state.notifications.quietHoursStartMinutes,
            endMinutes: state.notifications.quietHoursEndMinutes,
          ),
        ),
        SettingsQuietHoursRow(
          state: state,
          strings: strings,
          enabled: state.notifications.quietHoursEnabled,
        ),
      ],
    );
  }
}
