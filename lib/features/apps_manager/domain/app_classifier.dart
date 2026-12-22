import '../../../core/windows/appx_package_reader.dart';
import '../../../core/windows/uninstall_key_reader.dart';
import 'entities/installed_app.dart';

/// Turns raw registry and package records into rows with a kind and a risk.
///
/// Windows has no field that says "this is a system app", so the rules are
/// explicit here and covered by tests.
class AppClassifier {
  const AppClassifier._();

  /// Never offered for removal, whatever the entry's own flags say. Removing
  /// one of these breaks Windows itself or every app that links it.
  static const List<String> neverRemovablePatterns = <String>[
    'windows defender',
    'microsoft defender',
    'security platform',
    'servicing stack',
    'windows update',
    'microsoft .net',
    '.net runtime',
    'dotnet',
    'visual c++ 20',
    'vcredist',
    'webview2',
    'windows sdk',
    'microsoft edge update',
    'windows driver package',
  ];

  static InstalledApp fromUninstallEntry(UninstallEntry entry) {
    final String lowerName = entry.displayName.toLowerCase();
    final bool isUpdate = entry.releaseType.isNotEmpty ||
        entry.parentKeyName.isNotEmpty ||
        lowerName.startsWith('update for ');
    final String haystack =
        '${entry.displayName} ${entry.publisher} ${entry.installLocation}'
            .toLowerCase();
    final bool blocked =
        neverRemovablePatterns.any((String p) => haystack.contains(p));
    final String lowerLocation = entry.installLocation.toLowerCase();
    final bool system = entry.isSystemComponent ||
        (entry.publisher.toLowerCase().contains('microsoft') &&
            (lowerLocation.isEmpty || lowerLocation.startsWith(r'c:\windows')));

    final AppKind kind = isUpdate
        ? AppKind.update
        : system
            ? AppKind.systemComponent
            : AppKind.application;
    final RemovalRisk risk = blocked || kind == AppKind.update
        ? RemovalRisk.blocked
        : kind == AppKind.systemComponent
            ? RemovalRisk.system
            : entry.isPerUser
                ? RemovalRisk.standard
                : RemovalRisk.elevated;

    return InstalledApp(
      id: entry.registryPath,
      displayName: entry.displayName,
      publisher: entry.publisher,
      version: entry.displayVersion,
      installLocation: entry.installLocation,
      estimatedBytes: entry.estimatedSizeKb * 1024,
      installedOn: parseInstallDate(entry.installDate),
      kind: kind,
      risk: risk,
      isPerUser: entry.isPerUser,
      blockReason: blocked
          ? 'Windows or other apps depend on this component.'
          : kind == AppKind.update
              ? 'Windows Update entries are not removable from here.'
              : null,
      productCode: entry.productCode,
      uninstallCommand:
          entry.uninstallString.isEmpty ? null : entry.uninstallString,
      quietUninstallCommand: entry.quietUninstallString.isEmpty
          ? null
          : entry.quietUninstallString,
      registryPath: entry.registryPath,
    );
  }

  static InstalledApp fromAppxPackage(AppxPackageEntry package) {
    final bool framework = package.isFramework;
    final bool windowsSigned = package.isSystemSigned;
    return InstalledApp(
      id: 'appx:${package.packageFullName}',
      displayName: humanisePackageName(package.name),
      publisher: package.publisher,
      version: package.version,
      installLocation: package.installLocation,
      estimatedBytes: 0,
      kind: framework || windowsSigned
          ? AppKind.systemComponent
          : AppKind.storeApp,
      risk: framework
          ? RemovalRisk.blocked
          : windowsSigned
              ? RemovalRisk.system
              : RemovalRisk.standard,
      isPerUser: true,
      blockReason:
          framework ? 'Other Store apps depend on this package.' : null,
      packageFullName: package.packageFullName,
    );
  }

  /// `Microsoft.WindowsCalculator` -> `Windows Calculator`.
  static String humanisePackageName(String name) {
    if (name.isEmpty) return 'Store package';
    final String withoutPublisher =
        name.contains('.') ? name.substring(name.indexOf('.') + 1) : name;
    final String spaced = withoutPublisher
        .replaceAllMapped(RegExp(r'(?<=[a-z])(?=[A-Z])'), (Match m) => ' ')
        .replaceAll(RegExp(r'[._]'), ' ')
        .trim();
    return spaced.isEmpty ? name : spaced;
  }

  /// InstallDate is YYYYMMDD, and plenty of installers leave it blank.
  static DateTime? parseInstallDate(String raw) {
    if (raw.length != 8) return null;
    final int? year = int.tryParse(raw.substring(0, 4));
    final int? month = int.tryParse(raw.substring(4, 6));
    final int? day = int.tryParse(raw.substring(6, 8));
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    return DateTime(year, month, day);
  }
}
