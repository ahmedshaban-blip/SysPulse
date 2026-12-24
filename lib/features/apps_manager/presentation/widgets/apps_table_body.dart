import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../domain/entities/installed_app.dart';
import '../cubit/app_section.dart';
import '../cubit/apps_manager_state.dart';
import 'app_row.dart';
import 'apps_group_header.dart';

/// Scrolling list: normal applications first, system components in their own
/// block at the bottom.
class AppsTableBody extends StatelessWidget {
  const AppsTableBody({
    required this.state,
    required this.onRemove,
    super.key,
  });

  final AppsManagerState state;
  final void Function(InstalledApp app) onRemove;

  @override
  Widget build(BuildContext context) {
    final AppsStrings strings = AppsStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    final List<AppSection> sections = state.sections;

    if (sections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            state.apps.isEmpty ? strings.emptyNoApps : strings.emptyFilter,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ),
      );
    }

    final children = <Widget>[];
    for (final AppSection section in sections) {
      children.add(
        AppsGroupHeader(
          title: section.isSystem
              ? strings.sectionSystem
              : strings.sectionApplications,
          count: section.apps.length,
          isSystemGroup: section.isSystem,
        ),
      );
      for (final InstalledApp app in section.apps) {
        children.add(
          AppRow(
            key: ValueKey<String>(app.id),
            app: app,
            busy: state.busyAppId == app.id,
            onRemove: () => onRemove(app),
          ),
        );
      }
    }
    return ListView(children: children);
  }
}
