import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/service_strings.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';
import '../cubit/services_manager_state.dart';
import 'service_row.dart';
import 'service_startup_menu.dart';
import 'services_group_header.dart';

/// The scrolling list: normal services first, protected ones in their own block
/// at the bottom so they are never mixed into the middle of the table.
class ServicesTableBody extends StatelessWidget {
  const ServicesTableBody({
    required this.state,
    required this.onAction,
    required this.onStartupChoice,
    super.key,
  });

  final ServicesManagerState state;
  final void Function(WindowsService service, ServiceActionKind kind) onAction;
  final void Function(WindowsService service, StartupChoice choice)
      onStartupChoice;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final ServiceStrings strings = ServiceStrings.of(languageOf(context));
    final List<ServiceSection> sections = state.sections;

    if (sections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            state.services.isEmpty
                ? strings.emptyNoServices
                : strings.emptyFilter,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ),
      );
    }

    final children = <Widget>[];
    for (final ServiceSection section in sections) {
      final bool isProtected = section.kind == ServiceSectionKind.protected;
      children.add(
        ServicesGroupHeader(
          title: section.kind == ServiceSectionKind.protected
              ? strings.sectionProtected
              : strings.sectionServices,
          count: section.services.length,
          isProtectedGroup: isProtected,
        ),
      );
      for (final WindowsService service in section.services) {
        children.add(
          ServiceRow(
            key: ValueKey<String>(service.name),
            service: service,
            canAct: service.canBeControlled &&
                (!service.isProtected || state.isAdvancedMode),
            busy: state.busyServiceName == service.name,
            onAction: (ServiceActionKind kind) => onAction(service, kind),
            onStartupChoice: (StartupChoice choice) =>
                onStartupChoice(service, choice),
          ),
        );
      }
    }
    return ListView(children: children);
  }
}
