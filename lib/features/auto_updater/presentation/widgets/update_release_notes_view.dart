import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/release_notes.dart';
import '../l10n/update_strings.dart';
import 'release_note_line_view.dart';

/// What changed in the release, as a person wrote it: the GitHub body cleaned
/// of compare links and markdown markers, scrollable so a long changelog never
/// stretches the dialog off the screen.
class UpdateReleaseNotesView extends StatelessWidget {
  const UpdateReleaseNotesView({
    super.key,
    required this.notes,
    required this.strings,
  });

  final String notes;
  final UpdateStrings strings;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final ReleaseNotes parsed = ReleaseNotes.parse(notes);
    if (parsed.isEmpty) {
      return Text(
        strings.noNotes,
        style: TextStyle(
          fontSize: 12.5,
          fontStyle: FontStyle.italic,
          color: tokens.textSecondary,
        ),
      );
    }
    final TextStyle baseStyle = TextStyle(
      fontSize: 12.5,
      height: 1.45,
      color: tokens.textPrimary,
    );
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 220),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final ReleaseNoteLine line in parsed.lines)
              ReleaseNoteLineView(line: line, baseStyle: baseStyle),
          ],
        ),
      ),
    );
  }
}
