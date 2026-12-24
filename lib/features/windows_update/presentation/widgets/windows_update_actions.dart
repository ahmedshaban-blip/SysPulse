import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../cubit/windows_update_cubit.dart';
import '../l10n/windows_update_strings.dart';
import '../cubit/windows_update_state.dart';

/// The pause length, then the three controls: Pause, Disable, Restore.
class WindowsUpdateActions extends StatelessWidget {
  const WindowsUpdateActions({required this.state, super.key});

  final WindowsUpdateState state;

  @override
  Widget build(BuildContext context) {
    final WindowsUpdateCubit cubit = context.read<WindowsUpdateCubit>();
    final WindowsUpdateStrings strings =
        WindowsUpdateStrings.of(languageOf(context));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 6,
          children: <Widget>[
            for (int weeks = 1; weeks <= 5; weeks++)
              ChoiceChip(
                label: Text(
                  weeks == 1
                      ? strings.oneWeek
                      : fillTemplate(strings.weeks, <String, String>{
                          'n': '$weeks',
                        }),
                ),
                selected: state.weeks == weeks,
                onSelected: (_) => cubit.setWeeks(weeks),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton(
              onPressed: () => cubit.pauseForWeeks(state.weeks),
              child: Text(strings.pause),
            ),
            OutlinedButton(
              onPressed: cubit.disableServices,
              child: Text(strings.disable),
            ),
            OutlinedButton(
              onPressed: cubit.restore,
              child: Text(strings.restore),
            ),
          ],
        ),
      ],
    );
  }
}
