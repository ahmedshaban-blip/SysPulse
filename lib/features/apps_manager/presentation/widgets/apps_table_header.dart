import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import 'apps_table_layout.dart';

/// Column titles, using the same widths as the rows.
class AppsTableHeader extends StatelessWidget {
  const AppsTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final TextStyle style = AppTheme.mono(
      context,
      fontSize: 9,
      fontWeight: FontWeight.w700,
      color: tokens.textSecondary,
    );

    return Container(
      height: AppsTableLayout.headerHeight,
      padding: AppsTableLayout.horizontalPadding,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
              flex: 3, child: Text(strings.columnApplication, style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
              width: AppsTableLayout.type,
              child: Text(strings.columnType, style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
              width: AppsTableLayout.size,
              child: Text(strings.columnSize, style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.installed,
            child: Text(strings.columnInstalled, style: style),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          Expanded(flex: 2, child: Text(strings.columnLocation, style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.actions,
            child: Text(strings.columnActions,
                style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
