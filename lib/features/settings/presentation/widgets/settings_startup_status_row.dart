import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/startup_status.dart';
import '../cubit/settings_cubit.dart';
import '../l10n/settings_strings.dart';
import 'settings_startup_status_details.dart';

/// What Windows will really do at sign-in, read from the task itself: whether
/// it exists, which copy of SysPulse it runs, whether it runs elevated, whether
/// it survives battery power, and how its last run went. A checkbox cannot show
/// a task that points at a copy that is no longer there, and that is the
/// failure that looks like silence.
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
  bool _showDetails = false;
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
      // Windows' own sentence when there is one: a generic line tells him
      // nothing and gives him nothing to pass on.
      _note = ok
          ? widget.strings.startupRepaired
          : (cubit.lastStartupFailure ?? widget.strings.startupRepairFailed);
    });
    await _read();
  }

  String _label(StartupStatus status) {
    if (!status.needsRepair) return widget.strings.startupRegistered;
    if (!status.isRegistered) return widget.strings.startupMissing;
    if (!status.pointsAtThisBuild) return widget.strings.startupStale;
    return widget.strings.startupNotReady;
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
    final bool healthy = !status.needsRepair;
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
                  _label(status),
                  style: TextStyle(fontSize: 11.5, color: color),
                ),
              ),
              if (!healthy)
                FilledButton.icon(
                  onPressed: _busy ? null : _repair,
                  icon: _busy
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.build_outlined, size: 14),
                  label: Text(
                    widget.strings.startupRepair,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
          SettingsStartupStatusDetails(
            status: status,
            strings: widget.strings,
            expanded: _showDetails,
            onToggle: () => setState(() => _showDetails = !_showDetails),
            note: _note,
          ),
        ],
      ),
    );
  }
}
