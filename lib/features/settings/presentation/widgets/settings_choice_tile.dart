import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// One option in a choice list.
class SettingsChoice<T> {
  const SettingsChoice({required this.value, required this.label});

  final T value;
  final String label;
}

/// A labelled row that shows the current choice and opens the alternatives.
///
/// The alternatives are only built while the dialog is open, so the page never
/// carries text for a language or a theme the user has not chosen.
class SettingsChoiceTile<T> extends StatelessWidget {
  const SettingsChoiceTile({
    super.key,
    required this.label,
    required this.value,
    required this.choices,
    required this.onSelected,
  });

  final String label;
  final T value;
  final List<SettingsChoice<T>> choices;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final String current = choices
        .firstWhere(
          (SettingsChoice<T> choice) => choice.value == value,
          orElse: () => choices.first,
        )
        .label;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(label),
      trailing: Text(
        current,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: tokens.primary,
        ),
      ),
      onTap: () => _open(context),
    );
  }

  Future<void> _open(BuildContext context) async {
    final T? picked = await showDialog<T>(
      context: context,
      builder: (BuildContext dialogContext) => SimpleDialog(
        title: Text(label),
        children: <Widget>[
          for (final SettingsChoice<T> choice in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(choice.value),
              child: Text(choice.label),
            ),
        ],
      ),
    );
    if (picked != null) onSelected(picked);
  }
}
