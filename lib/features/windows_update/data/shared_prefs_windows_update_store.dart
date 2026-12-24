import 'package:shared_preferences/shared_preferences.dart';

import '../../services_manager/domain/entities/windows_service.dart';
import '../domain/entities/update_service_record.dart';
import '../domain/entities/windows_update_record.dart';
import '../domain/repositories/windows_update_store.dart';

/// The record on disk, beside the app's other settings. Everything is stored
/// as text so an older build never trips over a newer format.
class SharedPrefsWindowsUpdateStore implements WindowsUpdateStore {
  const SharedPrefsWindowsUpdateStore(this._prefs);

  final SharedPreferences _prefs;

  static const String pausedKey = 'syspulse_wu_paused_until_v1';
  static const String disabledKey = 'syspulse_wu_disabled_since_v1';
  static const String originalsKey = 'syspulse_wu_originals_v1';

  @override
  Future<WindowsUpdateRecord> load() async {
    return WindowsUpdateRecord(
      pausedUntil: DateTime.tryParse(_prefs.getString(pausedKey) ?? ''),
      disabledSince: DateTime.tryParse(_prefs.getString(disabledKey) ?? ''),
      originals:
          _decode(_prefs.getStringList(originalsKey) ?? const <String>[]),
    );
  }

  @override
  Future<void> save(WindowsUpdateRecord record) async {
    final DateTime? paused = record.pausedUntil;
    final DateTime? disabled = record.disabledSince;
    if (paused == null) {
      await _prefs.remove(pausedKey);
    } else {
      await _prefs.setString(pausedKey, paused.toIso8601String());
    }
    if (disabled == null) {
      await _prefs.remove(disabledKey);
    } else {
      await _prefs.setString(disabledKey, disabled.toIso8601String());
    }
    if (record.originals.isEmpty) {
      await _prefs.remove(originalsKey);
    } else {
      await _prefs.setStringList(originalsKey, _encode(record.originals));
    }
  }

  /// `name|startType|running|originalStart`, one service per entry. Older
  /// records have three fields and read back without an original value.
  List<String> _encode(Map<String, UpdateServiceRecord> originals) {
    return <String>[
      for (final UpdateServiceRecord record in originals.values)
        '${record.name}|${record.startType.name}|${record.wasRunning}|'
            '${record.originalStart ?? ''}',
    ];
  }

  Map<String, UpdateServiceRecord> _decode(List<String> entries) {
    final Map<String, UpdateServiceRecord> originals =
        <String, UpdateServiceRecord>{};
    for (final String entry in entries) {
      final List<String> parts = entry.split('|');
      if (parts.length < 3) continue;
      final String name = parts[0];
      originals[name] = UpdateServiceRecord(
        name: name,
        startType: ServiceStartType.values.firstWhere(
          (ServiceStartType type) => type.name == parts[1],
          orElse: () => ServiceStartType.unknown,
        ),
        wasRunning: parts[2] == 'true',
        originalStart: parts.length > 3 && parts[3].isNotEmpty
            ? int.tryParse(parts[3])
            : null,
      );
    }
    return originals;
  }
}
