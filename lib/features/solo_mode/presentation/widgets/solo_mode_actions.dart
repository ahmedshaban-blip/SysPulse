import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/l10n_fill.dart';
import '../cubit/solo_mode_cubit.dart';
import '../l10n/solo_mode_strings.dart';
import '../cubit/solo_mode_state.dart';

/// Start while there is nothing running, Restore once there is.
class SoloModeActions extends StatelessWidget {
  const SoloModeActions({
    required this.state,
    required this.strings,
    required this.onStart,
    super.key,
  });

  final SoloModeState state;
  final SoloModeStrings strings;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final SoloModeCubit cubit = context.read<SoloModeCubit>();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        if (!state.session.isActive)
          FilledButton(
            onPressed: state.isBusy ? null : onStart,
            child: Text(strings.start),
          )
        else
          OutlinedButton.icon(
            onPressed: state.isBusy ? null : cubit.restoreAll,
            icon: const Icon(Icons.restore, size: 16),
            label: Text(
              fillTemplate(strings.restoreFrozen, <String, String>{
                'n': '${state.frozenCount}',
              }),
            ),
          ),
        OutlinedButton(
          onPressed: state.isBusy ? null : cubit.refresh,
          child: Text(strings.refresh),
        ),
      ],
    );
  }
}
