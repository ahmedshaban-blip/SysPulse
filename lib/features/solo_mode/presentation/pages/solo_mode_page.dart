import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/solo_mode_strings.dart';
import '../../domain/entities/solo_group.dart';
import '../../domain/entities/solo_mode.dart';
import '../cubit/solo_mode_cubit.dart';
import '../cubit/solo_mode_state.dart';
import '../widgets/solo_close_confirm_dialog.dart';
import '../widgets/solo_group_row.dart';
import '../widgets/solo_mode_actions.dart';
import '../widgets/solo_mode_selector.dart';
import '../widgets/solo_mode_status_line.dart';

/// Solo Mode: pick what keeps running, choose what happens to the rest, and one
/// control that puts everything back.
class SoloModePage extends StatelessWidget {
  const SoloModePage({super.key});

  Future<void> _start(BuildContext context) async {
    final SoloModeCubit cubit = context.read<SoloModeCubit>();
    if (cubit.state.session.mode == SoloMode.close) {
      // Publish the plan first, then ask about exactly that plan.
      await cubit.start();
      if (!context.mounted) return;
      final bool confirmed = await showSoloCloseConfirmDialog(
        context,
        cubit.state.session.closePlan,
      );
      if (!confirmed || !context.mounted) return;
      await cubit.start(confirmed: true);
      return;
    }
    await cubit.start();
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final SoloModeStrings strings = SoloModeStrings.of(languageOf(context));
    return BlocBuilder<SoloModeCubit, SoloModeState>(
      builder: (BuildContext context, SoloModeState state) {
        final SoloModeCubit cubit = context.read<SoloModeCubit>();
        return Scaffold(
          backgroundColor: tokens.background,
          body: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.subtitle,
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                SoloModeSelector(
                  mode: state.session.mode,
                  onSelected: cubit.setMode,
                ),
                const SizedBox(height: 12),
                SoloModeStatusLine(state: state, strings: strings),
                const SizedBox(height: 10),
                SoloModeActions(
                  state: state,
                  strings: strings,
                  onStart: () => _start(context),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView(
                    children: <Widget>[
                      for (final SoloGroup group in state.groups)
                        SoloGroupRow(
                          group: group,
                          onTap: () => cubit.toggleSelection(
                            group.executableName,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
