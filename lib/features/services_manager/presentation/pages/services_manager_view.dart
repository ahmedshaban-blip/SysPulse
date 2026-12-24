import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/service_strings.dart';
import '../../domain/entities/windows_service.dart';
import '../cubit/service_action_kind.dart';
import '../cubit/service_action_messages.dart';
import '../cubit/services_manager_cubit.dart';
import '../cubit/services_manager_state.dart';
import '../widgets/advanced_mode_dialog.dart';
import '../widgets/protected_action_dialog.dart';
import '../widgets/service_startup_menu.dart';
import '../../../../core/widgets/action_feedback_bar.dart';
import '../widgets/services_header.dart';
import '../widgets/services_notice_banner.dart';
import '../widgets/services_table_body.dart';
import '../widgets/services_table_header.dart';
import '../widgets/services_toolbar.dart';

/// Full services screen: every Win32 service, what state it is in, and the
/// controls to change it.
class ServicesManagerView extends StatefulWidget {
  const ServicesManagerView({super.key});

  @override
  State<ServicesManagerView> createState() => _ServicesManagerViewState();
}

class _ServicesManagerViewState extends State<ServicesManagerView> {
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<ServicesManagerCubit>().load());
    });
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _runAction(
    ServicesManagerCubit cubit,
    WindowsService service,
    ServiceActionKind kind, {
    StartupChoice? choice,
  }) async {
    if (service.isProtected) {
      final bool confirmed = await showProtectedActionDialog(
        context,
        service: service,
        actionLabel: ServiceActionMessages.label(kind, cubit.strings),
      );
      if (!confirmed) return;
    }
    await cubit.perform(kind, service,
        startType: choice?.type, delayed: choice?.delayed ?? false);
  }

  Future<void> _toggleAdvancedMode(
      ServicesManagerCubit cubit, bool current) async {
    if (current) return cubit.setAdvancedMode(false);
    if (await showAdvancedModeDialog(context)) cubit.setAdvancedMode(true);
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tokens.borderSubtle),
      ),
      padding: const EdgeInsets.all(16),
      child: BlocBuilder<ServicesManagerCubit, ServicesManagerState>(
        builder: (BuildContext context, ServicesManagerState state) {
          final ServicesManagerCubit cubit =
              context.read<ServicesManagerCubit>();
          // The messages the cubit composes follow the chosen language.
          cubit.setStrings(ServiceStrings.of(languageOf(context)));
          return CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                  _searchFocus.requestFocus,
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ServicesHeader(
                  state: state,
                  onRefresh: () => unawaited(cubit.load()),
                  onElevate: () => unawaited(cubit.requestElevation()),
                ),
                const SizedBox(height: 14),
                ServicesToolbar(
                  state: state,
                  searchFocusNode: _searchFocus,
                  onQueryChanged: cubit.setSearchQuery,
                  onFilterChanged: cubit.setFilter,
                ),
                const SizedBox(height: 11),
                ServicesNoticeBanner(
                  isElevated: state.isElevated,
                  isAdvancedMode: state.isAdvancedMode,
                  onToggleAdvancedMode: () => unawaited(
                      _toggleAdvancedMode(cubit, state.isAdvancedMode)),
                  onElevate: () => unawaited(cubit.requestElevation()),
                ),
                const ServicesTableHeader(),
                Expanded(
                  child: state.isLoading && state.services.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : ServicesTableBody(
                          state: state,
                          onAction: (WindowsService service,
                                  ServiceActionKind kind) =>
                              unawaited(_runAction(cubit, service, kind)),
                          onStartupChoice:
                              (WindowsService service, StartupChoice choice) =>
                                  unawaited(_runAction(
                            cubit,
                            service,
                            ServiceActionKind.startupType,
                            choice: choice,
                          )),
                        ),
                ),
                ActionFeedbackBar(
                  statusMessage: state.statusMessage,
                  errorMessage: state.errorMessage,
                  loadError: state.loadError,
                  onDismiss: cubit.dismissFeedback,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
