import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/startup_status.dart';
import '../l10n/settings_strings.dart';

/// The lines under the start-with-Windows row. Plain words on the surface, and
/// the technical facts (the command, the run level, the battery condition, the
/// result code) behind Details, where they help the one person who asks for
/// them and worry nobody else.
class SettingsStartupStatusDetails extends StatelessWidget {
  const SettingsStartupStatusDetails({
    super.key,
    required this.status,
    required this.strings,
    required this.expanded,
    required this.onToggle,
    this.note,
  });

  final StartupStatus status;
  final SettingsStrings strings;
  final bool expanded;
  final VoidCallback onToggle;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final TextStyle quiet =
        TextStyle(fontSize: 10.5, color: tokens.textSecondary);
    String yesNo(bool? value) => value == true
        ? strings.startupYes
        : (value == false ? strings.startupNo : '—');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (status.pointsAtThisBuild)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              status.lastRunAt == null
                  ? strings.startupNeverRun
                  : fillTemplate(
                      strings.startupLastRun,
                      <String, String>{'when': status.lastRunAt!},
                    ),
              style: quiet,
            ),
          ),
        if (status.highestPrivilege == false)
          _line(strings.startupNotElevated, tokens.warning),
        if (status.startsOnBattery == false)
          _line(strings.startupOnBattery, tokens.warning),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              note!,
              style: TextStyle(fontSize: 11, color: tokens.textSecondary),
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: onToggle,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(0, 24),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              strings.startupDetails,
              style: const TextStyle(fontSize: 10.5),
            ),
          ),
        ),
        if (expanded) ...<Widget>[
          if (status.commandLine != null)
            Text(
              '${strings.startupCommand} ${status.commandLine}',
              style: quiet.copyWith(fontFamily: 'monospace'),
            ),
          Text(
            fillTemplate(
              strings.startupRunsElevated,
              <String, String>{'value': yesNo(status.highestPrivilege)},
            ),
            style: quiet,
          ),
          Text(
            fillTemplate(
              strings.startupStartsOnBattery,
              <String, String>{'value': yesNo(status.startsOnBattery)},
            ),
            style: quiet,
          ),
          if (status.lastResult != null)
            Text(
              fillTemplate(
                strings.startupLastResult,
                <String, String>{'value': status.lastResult!},
              ),
              style: quiet,
            ),
        ],
      ],
    );
  }

  Widget _line(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(text, style: TextStyle(fontSize: 10.5, color: color)),
      );
}
