import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';

/// Mono uppercase group title in the sidebar.
class SidebarSectionLabel extends StatelessWidget {
  const SidebarSectionLabel({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Text(
        label,
        style: AppTheme.mono(
          context,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: tokens.textSecondary,
        ),
      ),
    );
  }
}
