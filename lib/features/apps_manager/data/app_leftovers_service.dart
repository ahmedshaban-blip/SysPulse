import 'dart:io';

import 'package:path/path.dart' as p;

import '../domain/entities/installed_app.dart';
import '../domain/entities/leftover_item.dart';
import '../presentation/l10n/apps_strings_en.dart';

/// Finds what an uninstaller left behind, and deletes only what the user
/// ticked. Nothing here runs automatically.
class AppLeftoversService {
  const AppLeftoversService();
  Future<List<LeftoverItem>> scan(InstalledApp app) async {
    if (!Platform.isWindows) return const <LeftoverItem>[];
    final items = <LeftoverItem>[];
    final String location = app.installLocation.trim();
    if (location.isNotEmpty && Directory(location).existsSync()) {
      items.add(
        LeftoverItem(
          path: location,
          kind: LeftoverKind.folder,
          label: englishAppsStrings.installFolder,
        ),
      );
    }
    if (app.registryPath.isNotEmpty) {
      items.add(
        LeftoverItem(
          path: app.registryPath,
          kind: LeftoverKind.registryKey,
          label: englishAppsStrings.uninstallEntry,
        ),
      );
    }
    for (final MapEntry<String, String> root in _dataRoots().entries) {
      final String candidate = p.join(root.value, app.displayName);
      if (Directory(candidate).existsSync()) {
        items.add(
          LeftoverItem(
            path: candidate,
            kind: LeftoverKind.folder,
            label: root.key,
          ),
        );
      }
    }
    return items;
  }

  /// Returns the paths that were removed; failures stay in the list.
  Future<List<String>> delete(List<LeftoverItem> items) async {
    final removed = <String>[];
    for (final LeftoverItem item in items) {
      final bool ok = await _deleteOne(item);
      if (ok) removed.add(item.path);
    }
    return removed;
  }

  Future<bool> _deleteOne(LeftoverItem item) async {
    try {
      switch (item.kind) {
        case LeftoverKind.folder:
          final Directory directory = Directory(item.path);
          if (!directory.existsSync()) return false;
          await directory.delete(recursive: true);
          return true;
        case LeftoverKind.file:
          final File file = File(item.path);
          if (!file.existsSync()) return false;
          await file.delete();
          return true;
        case LeftoverKind.registryKey:
          final ProcessResult result =
              await Process.run('reg', <String>['delete', item.path, '/f']);
          return result.exitCode == 0;
      }
    } catch (_) {
      return false;
    }
  }

  Map<String, String> _dataRoots() {
    final Map<String, String> roots = <String, String>{};
    final String? localAppData = Platform.environment['LOCALAPPDATA'];
    final String? appData = Platform.environment['APPDATA'];
    final String? programData = Platform.environment['ProgramData'];
    if (localAppData != null) roots['Local app data'] = localAppData;
    if (appData != null) roots['Roaming app data'] = appData;
    if (programData != null) roots['Program data'] = programData;
    return roots;
  }
}
