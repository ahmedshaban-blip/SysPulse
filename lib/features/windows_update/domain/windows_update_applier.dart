import '../../services_manager/domain/entities/windows_service.dart';
import 'entities/update_service_record.dart';
import 'repositories/windows_update_registry_control.dart';
import 'repositories/windows_update_service_control.dart';
import 'repositories/windows_update_key_backup.dart';
import 'repositories/windows_update_system_writer.dart';
import 'update_key_writer.dart';

typedef DisableOutcome = ({
  Map<String, UpdateServiceRecord> originals,
  List<String> refused,

  /// Still enabled afterwards, named so the card never claims a full disable.
  List<String> stillEnabled,

  /// Why each refused service stayed enabled: the Win32 code and its name.
  Map<String, String> errors,

  /// The .reg copy taken before a SYSTEM write, per service.
  Map<String, String> backups,
});

typedef RestoreOutcome = ({List<String> refused, Map<String, String> errors});

class WindowsUpdateApplier {
  WindowsUpdateApplier(
    this._services, [
    WindowsUpdateRegistryControl? registry,
    WindowsUpdateSystemWriter? system,
    WindowsUpdateKeyBackup? backup,
  ]) : _keys = UpdateKeyWriter(registry, system, backup);

  final WindowsUpdateServiceControl _services;
  final UpdateKeyWriter _keys;
  static const int _startDisabled = 4;

  /// Records how each service looks before the first change, then disables it.
  /// An already-recorded service keeps its first record, so pressing Disable
  /// twice cannot lose the way back.
  Future<DisableOutcome> disable(
    Map<String, UpdateServiceRecord> alreadyKnown,
  ) async {
    final List<UpdateServiceRecord> current = await _services.readServices();
    final Map<String, UpdateServiceRecord> originals =
        <String, UpdateServiceRecord>{...alreadyKnown};
    for (final UpdateServiceRecord found in current) {
      originals.putIfAbsent(found.name, () => found);
    }
    final List<String> refused = <String>[];
    final Map<String, String> errors = <String, String>{};
    final Map<String, String> backups = <String, String>{};
    for (final UpdateServiceRecord found in current) {
      bool changed =
          await _services.setStartType(found.name, ServiceStartType.disabled);
      if (!changed) {
        // The SCM refused. The key may still accept it, and SYSTEM may accept
        // what an administrator cannot: refused here, accepted there is a
        // success, with the original value kept for Restore.
        final int? originalStart = await _keys.read(found.name);
        final WriteAttempt write =
            await _keys.write(found.name, _startDisabled);
        final String? reason = write.reason;
        if (write.backup != null) backups[found.name] = write.backup!;
        if (reason != null) {
          refused.add(found.name);
          errors[found.name] = reason;
          continue;
        }
        originals[found.name] = UpdateServiceRecord(
          name: found.name,
          startType: found.startType,
          wasRunning: found.wasRunning,
          originalStart: originalStart,
        );
        changed = true;
      }
      if (found.wasRunning && !await _services.stop(found.name)) {
        refused.add(found.name);
        errors[found.name] = 'the service did not stop';
      }
    }
    return (
      originals: originals,
      refused: refused,
      stillEnabled: await _stillEnabled(originals.keys.toSet()),
      errors: errors,
      backups: backups,
    );
  }

  /// Puts every start type back, restarting only what ran before. A service
  /// changed through the registry goes back the same way, exact value.
  Future<RestoreOutcome> restore(
    Map<String, UpdateServiceRecord> originals,
  ) async {
    final List<String> refused = <String>[];
    final Map<String, String> errors = <String, String>{};
    for (final UpdateServiceRecord found in originals.values) {
      bool changed;
      final int? originalStart = found.originalStart;
      if (originalStart != null) {
        final WriteAttempt write = await _keys.write(found.name, originalStart);
        final String? reason = write.reason;
        changed = reason == null;
        if (reason != null) errors[found.name] = reason;
        // Best effort through the SCM too, so Windows' cache agrees.
        if (changed) await _services.setStartType(found.name, found.startType);
      } else {
        changed = await _services.setStartType(found.name, found.startType);
      }
      if (!changed) {
        refused.add(found.name);
        continue;
      }
      if (found.wasRunning && !await _services.start(found.name)) {
        refused.add(found.name);
        errors[found.name] = 'the service did not start';
      }
    }
    return (refused: refused, errors: errors);
  }

  Future<List<String>> _stillEnabled(Set<String> names) async {
    final List<UpdateServiceRecord> current = await _services.readServices();
    final List<String> enabled = <String>[];
    for (final UpdateServiceRecord found in current) {
      if (!names.contains(found.name)) continue;
      if (found.startType != ServiceStartType.disabled) {
        final int? start = await _keys.read(found.name);
        if (start == _startDisabled) continue;
        enabled.add(found.name);
      }
    }
    enabled.sort();
    return enabled;
  }
}
