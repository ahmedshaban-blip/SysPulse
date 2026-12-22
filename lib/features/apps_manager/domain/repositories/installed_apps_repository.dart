import '../entities/installed_app.dart';
import '../entities/leftover_item.dart';
import '../entities/restore_point_result.dart';
import '../entities/uninstall_result.dart';

/// Contract the Apps Manager depends on; tests use a fake.
abstract class InstalledAppsRepository {
  /// Every installed program, Store package and system component.
  Future<List<InstalledApp>> listApps();

  /// Removes [app]. [allUsers] only applies to Store packages.
  ///
  /// A system component is refused unless [restorePointVerified] is true, which
  /// the caller may only set after [createVerifiedRestorePoint] confirmed a new
  /// point. That is the only way round the gate, and there is no other.
  Future<UninstallResult> uninstall(
    InstalledApp app, {
    required bool allUsers,
    required bool quiet,
    bool restorePointVerified = false,
  });

  /// Files, folders and registry keys the app left behind. Read-only.
  Future<List<LeftoverItem>> findLeftovers(InstalledApp app);

  /// Deletes exactly the items the user ticked, nothing else.
  Future<List<String>> deleteLeftovers(List<LeftoverItem> items);

  /// Creates a restore point and verifies one actually appeared. A zero exit
  /// from Windows is not evidence; only [RestorePointOutcome.created] is.
  Future<RestorePointResult> createVerifiedRestorePoint(String description);

  bool isElevated();

  Future<bool> requestElevation();
}
