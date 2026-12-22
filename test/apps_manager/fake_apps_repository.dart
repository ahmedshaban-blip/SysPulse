import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';
import 'package:syspulse/features/apps_manager/domain/entities/leftover_item.dart';
import 'package:syspulse/features/apps_manager/domain/entities/restore_point_result.dart';
import 'package:syspulse/features/apps_manager/domain/entities/uninstall_result.dart';
import 'package:syspulse/features/apps_manager/domain/repositories/installed_apps_repository.dart';

class FakeAppsRepository implements InstalledAppsRepository {
  FakeAppsRepository(this.apps);

  List<InstalledApp> apps;
  final List<String> calls = <String>[];
  UninstallResult result = const UninstallResult(UninstallOutcome.success);
  RestorePointResult restorePoint = RestorePointResult(
    RestorePointOutcome.created,
    createdAt: DateTime.utc(2026, 12, 22, 12),
  );
  bool elevated = true;
  List<LeftoverItem> leftovers = <LeftoverItem>[];

  @override
  Future<List<InstalledApp>> listApps() async => apps;

  @override
  Future<UninstallResult> uninstall(
    InstalledApp app, {
    required bool allUsers,
    required bool quiet,
    bool restorePointVerified = false,
  }) async {
    calls.add(
      'uninstall:${app.displayName}:allUsers=$allUsers:verified=$restorePointVerified',
    );
    if (result.isSuccess) {
      apps = apps.where((InstalledApp a) => a.id != app.id).toList();
    }
    return result;
  }

  @override
  Future<RestorePointResult> createVerifiedRestorePoint(String description) async {
    calls.add('restore:$description');
    return restorePoint;
  }

  @override
  Future<List<LeftoverItem>> findLeftovers(InstalledApp app) async => leftovers;

  @override
  Future<List<String>> deleteLeftovers(List<LeftoverItem> items) async {
    calls.add('delete:${items.length}');
    return items.map((LeftoverItem i) => i.path).toList();
  }

  @override
  bool isElevated() => elevated;

  @override
  Future<bool> requestElevation() async => true;
}

/// A minimal app for tests. Kept next to the fake so both live in one place.
InstalledApp sampleApp({
  String name = 'Figma',
  AppKind kind = AppKind.application,
  RemovalRisk risk = RemovalRisk.standard,
}) {
  return InstalledApp(
    id: name,
    displayName: name,
    publisher: 'Figma, Inc.',
    version: '1.0',
    installLocation: '',
    estimatedBytes: 0,
    kind: kind,
    risk: risk,
    isPerUser: true,
  );
}
