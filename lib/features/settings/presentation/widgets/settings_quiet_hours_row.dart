import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/widgets/directional_arrow.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';
import '../l10n/settings_strings.dart';

/// The two ends of the quiet window, as HH:mm, each editable through the
/// platform time picker.
class SettingsQuietHoursRow extends StatelessWidget {
  const SettingsQuietHoursRow({
    super.key,
    required this.state,
    required this.strings,
    required this.enabled,
  });

  final SettingsState state;
  final SettingsStrings strings;
  final bool enabled;

  static String clock(int minutes) {
    final int hour = minutes ~/ 60;
    final int minute = minutes % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 2, bottom: 6),
      child: Row(
        children: <Widget>[
          _ClockButton(
            label: clock(state.notifications.quietHoursStartMinutes),
            enabled: enabled,
            onPicked: (int minutes) => _apply(
              context,
              start: minutes,
              end: state.notifications.quietHoursEndMinutes,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: DirectionalArrow(
              size: 14,
              color: tokens.textSecondary,
            ),
          ),
          _ClockButton(
            label: clock(state.notifications.quietHoursEndMinutes),
            enabled: enabled,
            onPicked: (int minutes) => _apply(
              context,
              start: state.notifications.quietHoursStartMinutes,
              end: minutes,
            ),
          ),
        ],
      ),
    );
  }

  void _apply(BuildContext context, {required int start, required int end}) {
    context.read<SettingsCubit>().setQuietHours(
          enabled: true,
          startMinutes: start,
          endMinutes: end,
        );
  }
}

class _ClockButton extends StatelessWidget {
  const _ClockButton({
    required this.label,
    required this.enabled,
    required this.onPicked,
  });

  final String label;
  final bool enabled;
  final ValueChanged<int> onPicked;

  Future<void> _pick(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _parse(label),
    );
    if (picked == null) return;
    onPicked(picked.hour * 60 + picked.minute);
  }

  static TimeOfDay _parse(String clock) {
    final List<String> parts = clock.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 0,
      minute: int.tryParse(parts.last) ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return TextButton(
      onPressed: enabled ? () => _pick(context) : null,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          color: enabled ? tokens.primary : tokens.textSecondary,
        ),
      ),
    );
  }
}
