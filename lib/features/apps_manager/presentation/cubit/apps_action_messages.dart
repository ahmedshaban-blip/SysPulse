import '../../domain/entities/installed_app.dart';
import '../../domain/entities/restore_point_result.dart';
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

  /// Why the removal stopped before it started. Every case names what Windows
  /// did and what he can do about it.
  static String restorePointFailure(RestorePointResult result) {
    return switch (result.outcome) {
      RestorePointOutcome.notCreated =>
        'Windows did not create a new restore point, so nothing was removed. '
            'Windows allows one restore point per day; try again after that '
            'window, or check System Protection in Windows.',
      RestorePointOutcome.protectionDisabled =>
        'System Protection is off, so no restore point could be created. '
            'Nothing was removed. Turn System Protection on in Windows and '
            'try again.',
      RestorePointOutcome.queryFailed =>
        'SysPulse could not confirm that a restore point exists, so nothing '
            'was removed. Check System Protection in Windows and try again.',
      RestorePointOutcome.needsElevation =>
        'Creating a restore point needs administrator rights. Elevate SysPulse '
            'and try again.',
      RestorePointOutcome.unsupported =>
        'Restore points are not available on this machine, so nothing was '
            'removed.',
      RestorePointOutcome.created => '',
    };
  }

  static String blocked(InstalledApp app) =>
      '"${app.displayName}" is protected. ${app.blockReason ?? 'Windows depends on it.'}';

  static String leftoversDeleted(int count) => count == 0
      ? 'Nothing was deleted. Check the paths and try again.'
      : 'Deleted $count leftover ${count == 1 ? 'item' : 'items'}.';

  static String leftoversEmpty(InstalledApp app) =>
      'Nothing left behind for "${app.displayName}".';
}
