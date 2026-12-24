import 'package:flutter/material.dart';

import '../../domain/entities/installed_app.dart';
import '../../domain/entities/leftover_item.dart';
import '../../domain/entities/uninstall_result.dart';
import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/l10n/l10n_fill.dart';
import '../cubit/apps_manager_cubit.dart';
import '../l10n/apps_strings.dart';
import '../widgets/leftovers_dialog.dart';
import '../widgets/system_removal_dialog.dart';
import '../widgets/uninstall_confirm_dialog.dart';

/// Drives the removal sequence: pick the right confirmation for the risk, run
/// the uninstall, then offer the leftover review.
class AppsRemovalFlow {
  const AppsRemovalFlow({required this.context, required this.cubit});

  final BuildContext context;
  final AppsManagerCubit cubit;

  Future<void> remove(InstalledApp app) async {
    if (!app.canRemove) {
      await cubit.uninstall(app, allUsers: false);
      return;
    }
    if (app.needsTypedConfirmation) {
      final SystemRemovalChoice? choice =
          await showSystemRemovalDialog(context, app);
      if (choice == null) return;
      final UninstallResult? result =
          await cubit.uninstall(app, allUsers: false);
      if (result != null && result.isSuccess && choice.reviewLeftovers) {
        await reviewLeftovers(app);
      }
      return;
    }
    final UninstallChoice? choice = await showUninstallDialog(context, app);
    if (choice == null) return;
    final UninstallResult? result = await cubit.uninstall(
      app,
      allUsers: choice.allUsers,
      quiet: choice.quiet,
    );
    if (result != null && result.isSuccess) {
      await reviewLeftovers(app, onlyWhenFound: true);
    }
  }

  Future<void> reviewLeftovers(
    InstalledApp app, {
    bool onlyWhenFound = false,
  }) async {
    final List<LeftoverItem> items = await cubit.findLeftovers(app);
    if (!context.mounted) return;
    if (items.isEmpty) {
      if (!onlyWhenFound) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
            fillTemplate(
              AppsStrings.of(languageOf(context)).nothingLeftBehindPage,
              <String, String>{'app': app.displayName},
            ),
          )),
        );
      }
      return;
    }
    final List<LeftoverItem>? selected =
        await showLeftoversDialog(context, app: app, items: items);
    if (selected == null || selected.isEmpty) return;
    await cubit.deleteLeftovers(selected, app: app);
  }
}
