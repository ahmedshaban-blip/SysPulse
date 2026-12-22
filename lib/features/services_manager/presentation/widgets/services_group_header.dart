import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import 'service_table_layout.dart';

/// Section title above a block of rows, e.g. PROTECTED BY WINDOWS.
class ServicesGroupHeader extends StatelessWidget {
  const ServicesGroupHeader({
    required this.title,
    required this.count,
    this.isProtectedGroup = false,
    super.key,
  });

  final String title;
  final int count;
  final bool isProtectedGroup;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final Color accent = isProtectedGroup ? tokens.error : tokens.textSecondary;
    return Container(
      height: ServiceTableLayout.groupHeight,
      padding: ServiceTableLayout.horizontalPadding,
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.borderSubtle.withValues(alpha: 0.7)),
        ),
      ),
      child: Row(
        children: <Widget>[
          Text(
            title,
            style: AppTheme.mono(
              context,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: AppTheme.mono(
              context,
              fontSize: 9.5,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
