import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/startup_status.dart';
import '../cubit/settings_cubit.dart';
import '../l10n/settings_strings.dart';

/// What Windows will really do at sign-in, read from the task itself: whether
/// it exists, which copy of SysPulse it runs, and how its last run went. A
/// checkbox cannot show a task that points at a copy that is no longer there,
/// and that is the failure that looks like silence.
class SettingsStartupStatusRow extends StatefulWidget {
  const SettingsStartupStatusRow({super.key, required this.strings});

  final SettingsStrings strings;

  @override
  State<SettingsStartupStatusRow> createState() =>
      _SettingsStartupStatusRowState();
}

class _SettingsStartupStatusRowState extends State<SettingsStartupStatusRow> {
  StartupStatus? _status;
  bool _busy = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    final SettingsCubit cubit = context.read<SettingsCubit>();
    final StartupStatus status = await cubit.startupStatus();
    if (!mounted) return;
    setState(() => _status = status);
  }

  Future<void> _repair() async {
    setState(() {
      _busy = true;
      _note = null;
    });
    final SettingsCubit cubit = context.read<SettingsCubit>();
    final bool ok = await cubit.repairStartup();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _note =
          ok ? widget.strings.startupRepaired : widget.strings.startupRepairFailed;
    });
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final StartupStatus? status = _status;
    if (status == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    final bool healthy = status.pointsAtThisBuild;
    final Color color = healthy ? tokens.success : tokens.warning;
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                healthy ? Icons.check_circle_outline : Icons.error_outline,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  healthy
                      ? widget.strings.startupRegistered
                      : (status.isRegistered
                          ? widget.strings.startupStale
                          : widget.strings.startupMissing),
                  style: TextStyle(fontSize: 11.5, color: color),
                ),
              ),
              if (!healthy)
                TextButton(
                  onPressed: _busy ? null : _repair,
                  child: Text(
                    widget.strings.startupRepair,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
            ],
          ),
          if (!healthy && status.commandLine != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                '${widget.strings.startupCommand} ${status.commandLine}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontFamily: 'monospace',
                  color: tokens.textSecondary,
                ),
              ),
            ),
          if (healthy)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                status.lastRunAt == null
                    ? widget.strings.startupNeverRun
                    : fillTemplate(
                        widget.strings.startupLastRun,
                        <String, String>{
                          'when': status.lastRunAt!,
                          'result': status.lastResult ?? '—',
                        },
                      ),
                style: TextStyle(fontSize: 10.5, color: tokens.textSecondary),
              ),
            ),
          if (_note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _note!,
                style: TextStyle(fontSize: 11, color: tokens.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
