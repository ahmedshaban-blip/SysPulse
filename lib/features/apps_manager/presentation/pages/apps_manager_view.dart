import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../l10n/apps_strings.dart';
import '../../../../core/widgets/action_feedback_bar.dart';
import '../../domain/entities/installed_app.dart';
import '../cubit/apps_manager_cubit.dart';
import '../cubit/apps_manager_state.dart';
import '../widgets/apps_header.dart';
import '../widgets/apps_table_body.dart';
import '../widgets/apps_table_header.dart';
import '../widgets/apps_toolbar.dart';
import 'apps_removal_flow.dart';

/// Every installed program, Store package and system component, with the
/// removal path each one actually has.
class AppsManagerView extends StatefulWidget {
  const AppsManagerView({super.key});

  @override
  State<AppsManagerView> createState() => _AppsManagerViewState();
}

class _AppsManagerViewState extends State<AppsManagerView> {
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<AppsManagerCubit>().load());
    });
  }

  @override
  void dispose() {
    _searchFocus.dispose();
    super.dispose();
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
      child: BlocBuilder<AppsManagerCubit, AppsManagerState>(
        builder: (BuildContext context, AppsManagerState state) {
          final AppsManagerCubit cubit = context.read<AppsManagerCubit>();
          // The messages the cubit composes follow the chosen language.
          cubit.setStrings(AppsStrings.of(languageOf(context)));
          return CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                  _searchFocus.requestFocus,
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppsHeader(
                  state: state,
                  onRefresh: () => unawaited(cubit.load()),
                  onElevate: () => unawaited(cubit.requestElevation()),
                ),
                const SizedBox(height: 14),
                AppsToolbar(
                  state: state,
                  searchFocusNode: _searchFocus,
                  onQueryChanged: cubit.setSearchQuery,
                  onFilterChanged: cubit.setFilter,
                ),
                const SizedBox(height: 12),
                const AppsTableHeader(),
                Expanded(
                  child: state.isLoading && state.apps.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : AppsTableBody(
                          state: state,
                          onRemove: (InstalledApp app) => unawaited(
                            AppsRemovalFlow(context: context, cubit: cubit)
                                .remove(app),
                          ),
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
