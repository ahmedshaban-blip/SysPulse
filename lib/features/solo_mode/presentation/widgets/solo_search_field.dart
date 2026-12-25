import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/solo_mode_strings.dart';

/// The search box over the app list: type a name instead of scrolling to it.
class SoloSearchField extends StatelessWidget {
  const SoloSearchField({
    super.key,
    required this.controller,
    required this.strings,
    required this.onChanged,
  });

  final TextEditingController controller;
  final SoloModeStrings strings;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: TextStyle(fontSize: 13, color: tokens.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        hintText: strings.searchHint,
        hintStyle: TextStyle(fontSize: 13, color: tokens.textSecondary),
        prefixIcon: Icon(Icons.search, size: 17, color: tokens.textSecondary),
        prefixIconConstraints: const BoxConstraints(minWidth: 34),
        filled: true,
        fillColor: tokens.surfaceSubtle,
        contentPadding: const EdgeInsets.symmetric(vertical: 9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: tokens.primary),
        ),
      ),
    );
  }
}
