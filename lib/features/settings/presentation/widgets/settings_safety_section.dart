import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_process_list.dart';
import 'settings_toggle_tile.dart';

/// Safety: the confirmations, the restore point, and the two lists that decide
/// what SysPulse will not touch and what it will not ask about.
class SettingsSafetySection extends StatelessWidget {
  const SettingsSafetySection({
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
          label: strings.confirmKill,
          value: state.safety.confirmBeforeKill,
          onChanged: cubit.setConfirmBeforeKill,
        ),
        SettingsToggleTile(
          label: strings.confirmFreeze,
          value: state.safety.confirmBeforeFreeze,
          onChanged: cubit.setConfirmBeforeFreeze,
        ),
        SettingsToggleTile(
          label: strings.restorePoint,
          value: state.safety.restorePointBeforeCleaning,
          onChanged: cubit.setRestorePointBeforeCleaning,
        ),
        const Divider(height: 24),
        SettingsProcessList(
          label: strings.protectedProcesses,
          hint: 'brave.exe',
          addLabel: strings.add,
          removeLabel: strings.remove,
          emptyLabel: strings.emptyList,
          entries: state.safety.protectedProcesses,
          onAdd: cubit.addProtectedProcess,
          onRemove: cubit.removeProtectedProcess,
        ),
        const SizedBox(height: 12),
        SettingsProcessList(
          label: strings.exceptions,
          hint: 'game.exe',
          addLabel: strings.add,
          removeLabel: strings.remove,
          emptyLabel: strings.emptyList,
          entries: state.safety.exceptions,
          onAdd: cubit.addException,
          onRemove: cubit.removeException,
        ),
      ],
    );
  }
}
