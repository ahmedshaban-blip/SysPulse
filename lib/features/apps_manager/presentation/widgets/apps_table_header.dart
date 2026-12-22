import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import 'apps_table_layout.dart';

/// Column titles, using the same widths as the rows.
class AppsTableHeader extends StatelessWidget {
  const AppsTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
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
          Expanded(flex: 3, child: Text('APPLICATION', style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(width: AppsTableLayout.type, child: Text('TYPE', style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(width: AppsTableLayout.size, child: Text('SIZE', style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.installed,
            child: Text('INSTALLED', style: style),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          Expanded(flex: 2, child: Text('LOCATION', style: style)),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.actions,
            child: Text('ACTIONS', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
