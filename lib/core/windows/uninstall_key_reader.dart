import 'package:win32/win32.dart';

import 'registry_key_reader.dart';

/// One entry from a Windows uninstall key, with the values the Apps Manager
/// actually uses.
class UninstallEntry {
  const UninstallEntry({
    required this.hiveName,
    required this.subKey,
    required this.hive,
    required this.isPerUser,
    required this.displayName,
    required this.displayVersion,
    required this.publisher,
    required this.installLocation,
    required this.uninstallString,
    required this.quietUninstallString,
    required this.installDate,
    required this.releaseType,
    required this.parentKeyName,
    required this.estimatedSizeKb,
    required this.isSystemComponent,
    required this.isMsi,
    required this.productCode,
  });

  final String hiveName;
  final String subKey;
  final int hive;
  final bool isPerUser;
  final String displayName;
  final String displayVersion;
  final String publisher;
  final String installLocation;
  final String uninstallString;
  final String quietUninstallString;
  final String installDate;
  final String releaseType;
  final String parentKeyName;
  final int estimatedSizeKb;
  final bool isSystemComponent;
  final bool isMsi;
  final String? productCode;

  String get registryPath => '$hiveName\\$subKey';
}

/// Reads the three uninstall locations: machine-wide 64-bit, machine-wide
/// 32-bit (the WOW6432Node copy) and the per-user key.
class UninstallKeyReader {
  UninstallKeyReader({RegistryKeyReader? registry})
      : _registry = registry ?? RegistryKeyReader();

  static const String _uninstallPath =
      r'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall';
  static final RegExp _productCodePattern = RegExp(
    r'^\{[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}\}$',
  );

  final RegistryKeyReader _registry;

  List<UninstallEntry> readAll() {
    final entries = <UninstallEntry>[];
    entries.addAll(
        _read(hive: HKEY_LOCAL_MACHINE, hiveName: 'HKLM', view64: true));
    entries.addAll(
        _read(hive: HKEY_LOCAL_MACHINE, hiveName: 'HKLM', view64: false));
    entries.addAll(_read(
        hive: HKEY_CURRENT_USER,
        hiveName: 'HKCU',
        view64: true,
        isPerUser: true));
    return entries;
  }

  List<UninstallEntry> _read({
    required int hive,
    required String hiveName,
    required bool view64,
    bool isPerUser = false,
  }) {
    final entries = <UninstallEntry>[];
    for (final String subKey
        in _registry.subKeyNames(hive, _uninstallPath, view64: view64)) {
      final Map<String, Object> values =
          _registry.values(hive, '$_uninstallPath\\$subKey', view64: view64);
      final String name = _string(values['DisplayName']).trim();
      if (name.isEmpty) continue;
      entries.add(
        UninstallEntry(
          hiveName: hiveName,
          subKey: subKey,
          hive: hive,
          isPerUser: isPerUser,
          displayName: name,
          displayVersion: _string(values['DisplayVersion']).trim(),
          publisher: _string(values['Publisher']).trim(),
          installLocation: _string(values['InstallLocation']).trim(),
          uninstallString: _string(values['UninstallString']).trim(),
          quietUninstallString: _string(values['QuietUninstallString']).trim(),
          installDate: _string(values['InstallDate']).trim(),
          releaseType: _string(values['ReleaseType']).trim(),
          parentKeyName: _string(values['ParentKeyName']).trim(),
          estimatedSizeKb: _dword(values['EstimatedSize']),
          isSystemComponent: _dword(values['SystemComponent']) == 1,
          isMsi: _dword(values['WindowsInstaller']) == 1,
          productCode: _productCodePattern.hasMatch(subKey) ? subKey : null,
        ),
      );
    }
    return entries;
  }

  String _string(Object? value) => value is String ? value : '';

  int _dword(Object? value) => value is int ? value : 0;
}
