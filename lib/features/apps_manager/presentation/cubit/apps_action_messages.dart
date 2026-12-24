import '../../../../core/l10n/l10n_fill.dart';
import '../../domain/entities/installed_app.dart';
import '../../domain/entities/restore_point_result.dart';
import '../../domain/entities/uninstall_result.dart';
import '../l10n/apps_strings.dart';

/// Every user-facing sentence the Apps Manager says, in one place.
class AppsActionMessages {
  const AppsActionMessages._();

  static String message(
    UninstallResult result,
    InstalledApp app,
    AppsStrings strings,
  ) {
    return fillTemplate(
      switch (result.outcome) {
        UninstallOutcome.success => strings.removed,
        UninstallOutcome.successRebootRequired => strings.removedNeedsRestart,
        UninstallOutcome.cancelledByUser => strings.uninstallerCancelled,
        UninstallOutcome.alreadyRemoved => strings.alreadyGone,
        UninstallOutcome.accessDenied => strings.accessDenied,
        UninstallOutcome.notFound => strings.uninstallerMissing,
        UninstallOutcome.unsupported => strings.cannotRemove,
        UninstallOutcome.failed => strings.uninstallerFailed,
      },
      <String, String>{
        'app': app.displayName,
        'code': '${result.exitCode ?? 0}',
      },
    );
  }

  static bool isSuccess(UninstallResult result) =>
      result.outcome == UninstallOutcome.success ||
      result.outcome == UninstallOutcome.successRebootRequired ||
      result.outcome == UninstallOutcome.alreadyRemoved;

  /// Why the removal stopped before it started. Every case names what Windows
  /// did and what he can do about it.
  static String restorePointFailure(
    RestorePointResult result,
    AppsStrings strings,
  ) {
    return switch (result.outcome) {
      RestorePointOutcome.notCreated => strings.restoreDaily,
      RestorePointOutcome.protectionDisabled => strings.restoreOff,
      RestorePointOutcome.queryFailed => strings.restoreUnconfirmed,
      RestorePointOutcome.needsElevation => strings.restoreNeedsAdmin,
      RestorePointOutcome.unsupported => strings.restoreUnavailable,
      RestorePointOutcome.created => '',
    };
  }

  static String blocked(InstalledApp app, AppsStrings strings) =>
      fillTemplate(strings.protectedApp, <String, String>{
        'app': app.displayName,
        'reason': app.blockReason ?? strings.unknown,
      });

  static String leftoversDeleted(int count, AppsStrings strings) => count == 0
      ? strings.leftoversNothingDeleted
      : fillTemplate(strings.leftoversDeleted, <String, String>{
          'count': '$count',
        });

  static String leftoversEmpty(InstalledApp app, AppsStrings strings) =>
      fillTemplate(strings.nothingLeftBehind, <String, String>{
        'app': app.displayName,
      });
}
