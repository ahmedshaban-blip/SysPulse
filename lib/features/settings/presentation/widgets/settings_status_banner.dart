import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// The one line the screen says after an action: what happened, or what Windows
/// refused. Rendered once, at the top of the page, so nothing is said twice.
class SettingsStatusBanner extends StatelessWidget {
  const SettingsStatusBanner({super.key, required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final String? text = message;
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    final QuvloxTokens tokens = context.quvlox;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.infoSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline, size: 16, color: tokens.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: tokens.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
