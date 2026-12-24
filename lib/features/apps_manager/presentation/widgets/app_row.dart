import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../domain/entities/installed_app.dart';
import 'app_row_action.dart';
import 'app_type_badge.dart';
import 'apps_table_layout.dart';

/// One row: icon, name, publisher and version, type badge, size, install date,
/// location and the single removal action.
class AppRow extends StatelessWidget {
  const AppRow({
    required this.app,
    required this.busy,
    required this.onRemove,
    super.key,
  });

  final InstalledApp app;
  final bool busy;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final bool system = app.kind == AppKind.systemComponent;

    return Container(
      height: AppsTableLayout.rowHeight,
      padding: AppsTableLayout.horizontalPadding,
      decoration: BoxDecoration(
        color: app.risk == RemovalRisk.blocked
            ? tokens.errorSubtle.withValues(alpha: 0.14)
            : system
                ? tokens.warningSubtle.withValues(alpha: 0.26)
                : Colors.transparent,
        border: Border(
          bottom: BorderSide(color: tokens.borderSubtle.withValues(alpha: 0.5)),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 3,
            child: Row(
              children: <Widget>[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tokens.surfaceSubtle,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Text(
                    app.displayName.isEmpty
                        ? '?'
                        : app.displayName.substring(0, 1).toUpperCase(),
                    style: AppTheme.display(context, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        app.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        app.publisher.isEmpty
                            ? (app.version.isEmpty
                                ? strings.unknownPublisher
                                : app.version)
                            : '${app.publisher} · ${app.version}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.mono(
                          context,
                          fontSize: 10,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.type,
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppTypeBadge(app: app),
            ),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.size,
            child: Text(app.sizeLabel,
                style: AppTheme.mono(context, fontSize: 11.5)),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.installed,
            child: Text(
              app.installedLabel,
              style: AppTheme.mono(
                context,
                fontSize: 10.5,
                color: tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          Expanded(
            flex: 2,
            child: Text(
              app.installLocation.isEmpty
                  ? strings.notReported
                  : app.installLocation,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                context,
                fontSize: 10.5,
                color: tokens.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppsTableLayout.gap),
          SizedBox(
            width: AppsTableLayout.actions,
            child: Align(
              alignment: Alignment.centerRight,
              child: AppRowAction(app: app, busy: busy, onPressed: onRemove),
            ),
          ),
        ],
      ),
    );
  }
}
