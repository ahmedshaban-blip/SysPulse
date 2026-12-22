import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';
import 'package:syspulse/features/apps_manager/domain/entities/leftover_item.dart';
import 'package:syspulse/features/apps_manager/domain/entities/uninstall_result.dart';
import 'package:syspulse/features/apps_manager/domain/repositories/installed_apps_repository.dart';

class FakeAppsRepository implements InstalledAppsRepository {
  FakeAppsRepository(this.apps);

  List<InstalledApp> apps;
  final List<String> calls = <String>[];
  UninstallResult result = const UninstallResult(UninstallOutcome.success);
  bool restorePointWorks = true;
  bool elevated = true;
  List<LeftoverItem> leftovers = <LeftoverItem>[];

  @override
  Future<List<InstalledApp>> listApps() async => apps;

  @override
  Future<UninstallResult> uninstall(
    InstalledApp app, {
    required bool allUsers,
    required bool quiet,
  }) async {
    calls.add('uninstall:${app.displayName}:allUsers=$allUsers');
    if (result.isSuccess) {
      apps = apps.where((InstalledApp a) => a.id != app.id).toList();
    }
    return result;
  }

  @override
  Future<bool> createRestorePoint(String description) async {
    calls.add('restore:$description');
    return restorePointWorks;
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

InstalledApp _app({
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
