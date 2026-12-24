import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/solo_mode_cubit.dart';
import '../cubit/solo_mode_state.dart';

/// Start while there is nothing running, Restore once there is.
class SoloModeActions extends StatelessWidget {
  const SoloModeActions({required this.state, required this.onStart, super.key});

  final SoloModeState state;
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
            child: const Text('Start'),
          )
        else
          OutlinedButton.icon(
            onPressed: state.isBusy ? null : cubit.restoreAll,
            icon: const Icon(Icons.restore, size: 16),
            label: Text('Restore ${state.frozenCount} frozen'),
          ),
        OutlinedButton(
          onPressed: state.isBusy ? null : cubit.refresh,
          child: const Text('Refresh'),
        ),
      ],
    );
  }
}
