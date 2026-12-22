import '../domain/entities/installed_app.dart';

/// An executable plus arguments, never a shell string.
class UninstallCommand {
  const UninstallCommand(this.executable, this.arguments);

  final String executable;
  final List<String> arguments;

  String get display => '$executable ${arguments.join(' ')}'.trim();
}

/// Builds the removal command for an app.
///
/// The rule is: use the vendor's own uninstaller when it exists, MSI when the
/// entry is an MSI product, and the Appx cmdlet for Store packages. Nothing is
/// invented, and nothing is passed through a shell.
UninstallCommand? buildUninstallCommand(
  InstalledApp app, {
  required bool quiet,
  required bool allUsers,
}) {
  if (app.isStoreApp) {
    final String? fullName = app.packageFullName;
    if (fullName == null) return null;
    final String script = allUsers
        ? "Get-AppxPackage -AllUsers -Package '$fullName' | Remove-AppxPackage -AllUsers"
        : "Remove-AppxPackage -Package '$fullName'";
    return UninstallCommand('powershell', <String>[
      '-NoProfile',
      '-NonInteractive',
      '-WindowStyle',
      'Hidden',
      '-Command',
      script,
    ]);
  }

  final String? productCode = app.productCode;
  if (productCode != null) {
    return UninstallCommand('msiexec.exe', <String>[
      '/x',
      productCode,
      if (quiet) '/qn' else '/qb',
      '/norestart',
    ]);
  }

  final String? raw = quiet && app.quietUninstallCommand != null
      ? app.quietUninstallCommand
      : app.uninstallCommand;
  if (raw == null || raw.trim().isEmpty) return null;
  return parseCommandLine(raw);
}

/// Splits a Windows command line into executable and arguments, respecting
/// quotes. Registry uninstall strings are full command lines, not argv.
UninstallCommand? parseCommandLine(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final List<String> parts = <String>[];
  final StringBuffer current = StringBuffer();
  bool inQuotes = false;
  for (var index = 0; index < trimmed.length; index++) {
    final String char = trimmed[index];
    if (char == '"') {
      inQuotes = !inQuotes;
      continue;
    }
    if (char == ' ' && !inQuotes) {
      if (current.isNotEmpty) {
        parts.add(current.toString());
        current.clear();
      }
      continue;
    }
    current.write(char);
  }
  if (current.isNotEmpty) parts.add(current.toString());
  if (parts.isEmpty) return null;
  return UninstallCommand(parts.first, parts.sublist(1));
}
