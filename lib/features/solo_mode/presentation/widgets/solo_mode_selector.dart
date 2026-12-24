import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/solo_mode_strings.dart';
import '../../domain/entities/solo_mode.dart';

/// Freeze or Close, with the line that says what each one does.
class SoloModeSelector extends StatelessWidget {
  const SoloModeSelector({
    super.key,
    required this.mode,
    required this.onSelected,
  });

  final SoloMode mode;
  final ValueChanged<SoloMode> onSelected;

  @override
  Widget build(BuildContext context) {
    final SoloModeStrings strings = SoloModeStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SegmentedButton<SoloMode>(
          segments: <ButtonSegment<SoloMode>>[
            for (final SoloMode option in SoloMode.values)
              ButtonSegment<SoloMode>(
                value: option,
                label: Text(option.label),
              ),
          ],
          selected: <SoloMode>{mode},
          onSelectionChanged: (Set<SoloMode> selection) =>
              onSelected(selection.first),
        ),
        const SizedBox(height: 6),
        Text(
          mode == SoloMode.freeze ? strings.freezeNote : strings.closeNote,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: tokens.textSecondary,
          ),
        ),
      ],
    );
  }
}
