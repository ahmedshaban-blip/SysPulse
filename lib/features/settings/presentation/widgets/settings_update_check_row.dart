import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../auto_updater/presentation/cubit/update_cubit.dart';
import '../../../auto_updater/presentation/cubit/update_state.dart';
import '../../../auto_updater/presentation/widgets/update_dialog.dart';
import '../l10n/settings_strings.dart';

/// "Check for updates", with the four things it can say, and the same dialog the
/// startup check uses when there is something to install.
class SettingsUpdateCheckRow extends StatelessWidget {
  const SettingsUpdateCheckRow({super.key, required this.strings});

  final SettingsStrings strings;

  /// The updater is optional here: a surface pumped without it (a widget test,
  /// or a build with the updater removed) simply has no check control.
  UpdateCubit? _updaterOrNull(BuildContext context) {
    try {
      return context.read<UpdateCubit>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    if (_updaterOrNull(context) == null) return const SizedBox.shrink();
    return BlocBuilder<UpdateCubit, UpdateState>(
      builder: (BuildContext context, UpdateState state) {
        final UpdateCubit cubit = context.read<UpdateCubit>();
        final bool busy = state.status == UpdateStatus.checking;
        final bool hasUpdate =
            state.outcome == UpdateOutcome.available && state.release != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () {
                          if (hasUpdate) {
                            showUpdateDialog(context, state.release!);
                          } else {
                            cubit.checkNow();
                          }
                        },
                  icon: busy
                      ? const SizedBox(
                          width: 13,
                          height: 13,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          hasUpdate ? Icons.download : Icons.refresh,
                          size: 16,
                        ),
                  label: Text(
                    hasUpdate
                        ? '${strings.installVersion} '
                            '${state.release!.version?.toString() ?? ''}'
                        : strings.checkForUpdates,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _line(state, strings),
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: state.outcome == UpdateOutcome.failed
                    ? tokens.error
                    : tokens.textSecondary,
              ),
            ),
          ],
        );
      },
    );
  }

  String _line(UpdateState state, SettingsStrings strings) {
    switch (state.outcome) {
      case UpdateOutcome.none:
        return state.status == UpdateStatus.checking
            ? strings.checkingForUpdates
            : strings.checkForUpdatesHint;
      case UpdateOutcome.upToDate:
        return '${strings.upToDate} (${state.runningVersion})';
      case UpdateOutcome.available:
        final String version = state.release?.version?.toString() ?? '';
        final String notes = state.release?.notes.trim() ?? '';
        return notes.isEmpty
            ? '${strings.updateAvailable}: $version'
            : '${strings.updateAvailable}: $version — $notes';
      case UpdateOutcome.failed:
        return '${strings.updateCheckFailed} '
            '${state.failureReason ?? strings.updateCheckFailedUnknown}';
    }
  }
}
