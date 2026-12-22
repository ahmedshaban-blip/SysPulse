import '../entities/installed_app.dart';
import '../entities/leftover_item.dart';
import '../entities/uninstall_result.dart';

/// Contract the Apps Manager depends on; tests use a fake.
abstract class InstalledAppsRepository {
  /// Every installed program, Store package and system component.
  Future<List<InstalledApp>> listApps();

  /// Removes [app]. [allUsers] only applies to Store packages.
  Future<UninstallResult> uninstall(
    InstalledApp app, {
    required bool allUsers,
    required bool quiet,
  });

  /// Files, folders and registry keys the app left behind. Read-only.
  Future<List<LeftoverItem>> findLeftovers(InstalledApp app);

  /// Deletes exactly the items the user ticked, nothing else.
  Future<List<String>> deleteLeftovers(List<LeftoverItem> items);

  /// Creates a Windows restore point. False when System Protection is off or
  /// the process is not elevated, which the caller must handle.
  Future<bool> createRestorePoint(String description);

  bool isElevated();

  Future<bool> requestElevation();
}
