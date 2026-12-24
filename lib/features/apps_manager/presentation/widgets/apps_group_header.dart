import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import 'apps_table_layout.dart';

/// Section title above a block of rows.
class AppsGroupHeader extends StatelessWidget {
  const AppsGroupHeader({
    required this.title,
    required this.count,
    this.isSystemGroup = false,
    super.key,
  });

  final String title;
  final int count;
  final bool isSystemGroup;

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final Color accent = isSystemGroup ? tokens.warning : tokens.textSecondary;
    return Container(
      height: AppsTableLayout.groupHeight,
      padding: AppsTableLayout.horizontalPadding,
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
            style: AppTheme.mono(context,
                fontSize: 9.5, color: tokens.textSecondary),
          ),
          if (isSystemGroup) ...<Widget>[
            const SizedBox(width: 8),
            Text(
              strings.groupGatedSuffix,
              style: AppTheme.mono(
                context,
                fontSize: 9,
                color: tokens.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
