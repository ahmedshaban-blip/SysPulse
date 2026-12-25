import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../cubit/solo_mode_cubit.dart';
import '../cubit/solo_mode_state.dart';
import '../l10n/solo_mode_strings.dart';

/// Says Solo Mode is running, wherever the user is in the app, and stops it in
/// one click. It sits in the title bar, so every surface shows it, and it takes
/// no space at all when no session is running.
class SoloActivePill extends StatelessWidget {
  const SoloActivePill({super.key, this.cubit});

  /// Left out, the app-wide cubit is used; a test passes its own.
  final SoloModeCubit? cubit;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final SoloModeCubit solo = cubit ?? sl<SoloModeCubit>();
    return BlocBuilder<SoloModeCubit, SoloModeState>(
      bloc: solo,
      builder: (BuildContext context, SoloModeState state) {
        if (!state.session.isActive) return const SizedBox.shrink();
        final SoloModeStrings strings =
            SoloModeStrings.of(languageOf(context));
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tokens.accent),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(Icons.do_not_disturb_on, size: 13, color: tokens.accent),
                const SizedBox(width: 6),
                Text(
                  strings.activePillTitle,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: tokens.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  fillTemplate(strings.activePillCounts, <String, String>{
                    'frozen': '${state.frozenCount}',
                    'closed': '${state.closedCount}',
                  }),
                  style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: state.isBusy ? null : solo.restoreAll,
                  style: TextButton.styleFrom(
                    foregroundColor: tokens.onAccent,
                    backgroundColor: tokens.accent,
                    minimumSize: const Size(0, 24),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  child: Text(
                    strings.stopSolo,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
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
