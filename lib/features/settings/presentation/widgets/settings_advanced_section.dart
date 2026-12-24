import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/windows/win32_privilege_service.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';
import 'settings_toggle_tile.dart';

/// Advanced: diagnostics, where the logs are, and the elevation SysPulse is
/// actually running with, read from Windows rather than remembered.
class SettingsAdvancedSection extends StatelessWidget {
  const SettingsAdvancedSection({
    super.key,
    required this.state,
    required this.strings,
  });

  final SettingsState state;
  final SettingsStrings strings;

  /// False off Windows, and false when the container has no privilege service,
  /// so a widget test never has to fake a token.
  static bool _isElevated() {
    try {
      if (GetIt.I.isRegistered<Win32PrivilegeService>()) {
        return GetIt.I<Win32PrivilegeService>().isElevated();
      }
    } catch (_) {
      return false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final bool elevated = _isElevated();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SettingsToggleTile(
          label: strings.diagnostics,
          value: state.advanced.diagnosticsEnabled,
          onChanged: context.read<SettingsCubit>().setDiagnosticsEnabled,
        ),
        const Divider(height: 24),
        _InfoRow(label: strings.logPath, value: state.logPath),
        _InfoRow(
          label: strings.elevation,
          value: elevated ? strings.administrator : strings.standardUser,
        ),
        const SizedBox(height: 8),
        Text(
          elevated
              ? 'SysPulse is running as Administrator, so process control and '
                  'cleaning are fully available.'
              : 'SysPulse is running as a standard user. Windows will ask before '
                  'anything that needs Administrator.',
          style: TextStyle(
            fontSize: 12,
            height: 1.45,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
