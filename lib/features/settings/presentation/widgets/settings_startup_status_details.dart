import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/startup_status.dart';
import '../l10n/settings_strings.dart';

/// The lines under the start-with-Windows row: what Windows actually has, and
/// what it will do with it at sign-in. The run level and the battery condition
/// live in the task's own definition, and both of them decide whether a
/// registered entry ever produces a running app.
class SettingsStartupStatusDetails extends StatelessWidget {
  const SettingsStartupStatusDetails({
    super.key,
    required this.status,
    required this.strings,
    this.note,
  });

  final StartupStatus status;
  final SettingsStrings strings;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final TextStyle quiet =
        TextStyle(fontSize: 10.5, color: tokens.textSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (!status.pointsAtThisBuild && status.commandLine != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              '${strings.startupCommand} ${status.commandLine}',
              style: quiet.copyWith(fontFamily: 'monospace'),
            ),
          ),
        if (status.pointsAtThisBuild)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              status.lastRunAt == null
                  ? strings.startupNeverRun
                  : fillTemplate(
                      strings.startupLastRun,
                      <String, String>{
                        'when': status.lastRunAt!,
                        'result': status.lastResult ?? '—',
                      },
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
      ],
    );
  }

  Widget _line(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(text, style: TextStyle(fontSize: 10.5, color: color)),
      );
}
