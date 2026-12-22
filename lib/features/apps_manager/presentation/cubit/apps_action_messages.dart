import '../../domain/entities/installed_app.dart';
import '../../domain/entities/uninstall_result.dart';

/// Every user-facing sentence the Apps Manager says, in one place.
class AppsActionMessages {
  const AppsActionMessages._();

  static String message(UninstallResult result, InstalledApp app) {
    return switch (result.outcome) {
      UninstallOutcome.success => 'Removed "${app.displayName}".',
      UninstallOutcome.successRebootRequired =>
        'Removed "${app.displayName}". Windows asks for a restart to finish.',
      UninstallOutcome.cancelledByUser =>
        'The uninstaller was cancelled, so "${app.displayName}" is still installed.',
      UninstallOutcome.alreadyRemoved =>
        '"${app.displayName}" was already gone. The entry has been cleaned up.',
      UninstallOutcome.accessDenied =>
        'Windows denied the removal. Elevate SysPulse with UAC and try again.',
      UninstallOutcome.notFound =>
        'The uninstaller for "${app.displayName}" could not be found.',
      UninstallOutcome.unsupported => 'SysPulse cannot remove "${app.displayName}".',
      UninstallOutcome.failed =>
        'The uninstaller failed (code ${result.exitCode ?? 0}).',
    };
  }

  static bool isSuccess(UninstallResult result) =>
      result.outcome == UninstallOutcome.success ||
      result.outcome == UninstallOutcome.successRebootRequired ||
      result.outcome == UninstallOutcome.alreadyRemoved;

  static String blocked(InstalledApp app) =>
      '"${app.displayName}" is protected. ${app.blockReason ?? 'Windows depends on it.'}';

  static String leftoversDeleted(int count) => count == 0
      ? 'Nothing was deleted. Check the paths and try again.'
      : 'Deleted $count leftover ${count == 1 ? 'item' : 'items'}.';

  static String leftoversEmpty(InstalledApp app) =>
      'Nothing left behind for "${app.displayName}".';
}
