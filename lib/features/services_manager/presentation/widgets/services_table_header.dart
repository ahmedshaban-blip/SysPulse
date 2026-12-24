import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/service_strings.dart';
import 'service_table_layout.dart';

/// Column titles. Widths come from [ServiceTableLayout] so the header and the
/// rows cannot drift apart.
class ServicesTableHeader extends StatelessWidget {
  const ServicesTableHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final TextStyle style = AppTheme.mono(
      context,
      fontSize: 9,
      fontWeight: FontWeight.w700,
      color: tokens.textSecondary,
    );

    return Container(
      height: ServiceTableLayout.headerHeight,
      padding: ServiceTableLayout.horizontalPadding,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.borderSubtle)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(strings.columnService, style: style)),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
              width: ServiceTableLayout.status,
              child: Text(strings.columnStatus, style: style)),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
              width: ServiceTableLayout.startup,
              child: Text(strings.columnStartup, style: style)),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
              width: ServiceTableLayout.logon,
              child: Text(strings.columnLogon, style: style)),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
              width: ServiceTableLayout.pid,
              child: Text(strings.columnPid, style: style)),
          const SizedBox(width: ServiceTableLayout.gap),
          SizedBox(
            width: ServiceTableLayout.actions,
            child: Text(strings.columnActions,
                style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}
