import 'dart:io';

import '../../../core/windows/appx_package_reader.dart';
import '../../../core/windows/uninstall_key_reader.dart';
import '../../../core/windows/win32_privilege_service.dart';
import '../domain/app_classifier.dart';
import '../domain/entities/installed_app.dart';
import '../domain/entities/leftover_item.dart';
import '../domain/entities/uninstall_result.dart';
import '../domain/repositories/installed_apps_repository.dart';
import 'app_leftovers_service.dart';
import 'uninstall_command.dart';
import 'win32_app_uninstaller.dart';

/// Win32 implementation of [InstalledAppsRepository]: uninstall keys, MSIX
/// packages, the vendor uninstallers and the leftover scan.
class Win32InstalledAppsRepository implements InstalledAppsRepository {
  Win32InstalledAppsRepository({
    required UninstallKeyReader uninstallKeyReader,
    required AppxPackageReader appxReader,
    required Win32AppUninstaller uninstaller,
    required AppLeftoversService leftoversService,
    required Win32PrivilegeService privilegeService,
  })  : _uninstallKeyReader = uninstallKeyReader,
        _appxReader = appxReader,
        _uninstaller = uninstaller,
        _leftoversService = leftoversService,
        _privilegeService = privilegeService;

  final UninstallKeyReader _uninstallKeyReader;
  final AppxPackageReader _appxReader;
  final Win32AppUninstaller _uninstaller;
  final AppLeftoversService _leftoversService;
  final Win32PrivilegeService _privilegeService;

  @override
  Future<List<InstalledApp>> listApps() async {
    if (!Platform.isWindows) return const <InstalledApp>[];
    final apps = <InstalledApp>[];
    final Set<String> seen = <String>{};

    for (final UninstallEntry entry in _uninstallKeyReader.readAll()) {
      final InstalledApp app = AppClassifier.fromUninstallEntry(entry);
      if (seen.add(_key(app))) apps.add(app);
    }

    for (final AppxPackageEntry package in await _appxReader.read()) {
      if (package.isFramework) continue;
      final InstalledApp app = AppClassifier.fromAppxPackage(package);
      if (seen.add(_key(app))) apps.add(app);
    }
    return apps;
  }

  @override
  Future<UninstallResult> uninstall(
    InstalledApp app, {
    required bool allUsers,
    required bool quiet,
  }) async {
    if (!app.canRemove) {
      return const UninstallResult(UninstallOutcome.unsupported);
    }
    final UninstallCommand? command =
        buildUninstallCommand(app, quiet: quiet, allUsers: allUsers);
    if (command == null) {
      return const UninstallResult(UninstallOutcome.unsupported);
    }
    return _uninstaller.run(command);
  }

  @override
  Future<List<LeftoverItem>> findLeftovers(InstalledApp app) =>
      _leftoversService.scan(app);

  @override
  Future<List<String>> deleteLeftovers(List<LeftoverItem> items) =>
      _leftoversService.delete(items);

  @override
  Future<bool> createRestorePoint(String description) async {
    if (!Platform.isWindows) return false;
    // PowerShell single-quoted string: doubling the quote is the only escape.
    final String safe = description.replaceAll("'", "''");
    try {
      final ProcessResult result = await Process.run(
        'powershell',
        <String>[
          '-NoProfile',
          '-NonInteractive',
          '-WindowStyle',
          'Hidden',
          '-Command',
          "Checkpoint-Computer -Description '$safe' -RestorePointType MODIFY_SETTINGS",
        ],
        runInShell: false,
      );
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }

  @override
  bool isElevated() => _privilegeService.isElevated();

  @override
  Future<bool> requestElevation() => _privilegeService.requestAdminElevation();

  String _key(InstalledApp app) =>
      '${app.displayName.toLowerCase()}|${app.version.toLowerCase()}';
}
