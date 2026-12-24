import 'dart:convert';
import 'dart:io';

/// One MSIX / Store package registered for the current user.
class AppxPackageEntry {
  const AppxPackageEntry({
    required this.name,
    required this.packageFullName,
    required this.publisher,
    required this.version,
    required this.installLocation,
    required this.isFramework,
    required this.signatureKind,
  });

  final String name;
  final String packageFullName;
  final String publisher;
  final String version;
  final String installLocation;
  final bool isFramework;
  final String signatureKind;

  bool get isSystemSigned => signatureKind.toLowerCase() == 'system';
}

/// Lists Store / MSIX packages.
///
/// PowerShell is the only reliable way to ask for the package list from Dart
/// without a WinRT projection, and this runs once per refresh, not per row.
class AppxPackageReader {
  const AppxPackageReader();

  static const String _script = r'''
Get-AppxPackage | Select-Object Name, PackageFullName, PublisherDisplayName,
  @{n='Version';e={$_.Version.ToString()}}, InstallLocation, IsFramework, SignatureKind |
  ConvertTo-Json -Compress
''';

  Future<List<AppxPackageEntry>> read() async {
    if (!Platform.isWindows) return const <AppxPackageEntry>[];
    try {
      final ProcessResult result = await Process.run(
        'powershell',
        const <String>[
          '-NoProfile',
          '-NonInteractive',
          '-WindowStyle',
          'Hidden',
          '-Command',
          _script,
        ],
        runInShell: false,
      );
      if (result.exitCode != 0) return const <AppxPackageEntry>[];
      final String raw = result.stdout.toString().trim();
      if (raw.isEmpty) return const <AppxPackageEntry>[];
      final dynamic decoded = jsonDecode(raw);
      final List<dynamic> items =
          decoded is List<dynamic> ? decoded : <dynamic>[decoded];
      final packages = <AppxPackageEntry>[];
      for (final dynamic item in items) {
        if (item is! Map<String, dynamic>) continue;
        final String fullName =
            (item['PackageFullName'] as String? ?? '').trim();
        if (fullName.isEmpty) continue;
        packages.add(
          AppxPackageEntry(
            name: (item['Name'] as String? ?? '').trim(),
            packageFullName: fullName,
            publisher: (item['PublisherDisplayName'] as String? ?? '').trim(),
            version: (item['Version'] as String? ?? '').trim(),
            installLocation: (item['InstallLocation'] as String? ?? '').trim(),
            isFramework: item['IsFramework'] == true,
            signatureKind: (item['SignatureKind'] as String? ?? '').trim(),
          ),
        );
      }
      return packages;
    } catch (_) {
      return const <AppxPackageEntry>[];
    }
  }
}
