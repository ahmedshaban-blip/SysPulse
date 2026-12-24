import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// The settings document the user just exported, shown so it can be copied by
/// hand as well as from the clipboard.
class SettingsExportedDocument extends StatelessWidget {
  const SettingsExportedDocument({super.key, required this.document});

  final String document;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      constraints: const BoxConstraints(maxHeight: 180),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: SingleChildScrollView(
        child: SelectableText(
          document,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11.5,
            height: 1.4,
            color: tokens.textPrimary,
          ),
        ),
      ),
    );
  }
}
