import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/update_strings.dart';

/// The release body as GitHub stores it, scrollable and selectable, so a long
/// changelog never stretches the dialog off the screen.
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
    final String text = notes.trim();
    if (text.isEmpty) {
      return Text(
        strings.noNotes,
        style: TextStyle(
          fontSize: 12.5,
          fontStyle: FontStyle.italic,
          color: tokens.textSecondary,
        ),
      );
    }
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
        child: SelectableText(
          text,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.5,
            color: tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
