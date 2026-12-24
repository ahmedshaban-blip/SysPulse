import '../../services_manager/domain/entities/windows_service.dart';
import 'entities/registry_write_outcome.dart';
import 'entities/update_service_record.dart';
import 'repositories/windows_update_registry_control.dart';
import 'repositories/windows_update_service_control.dart';
import 'repositories/windows_update_system_writer.dart';

typedef DisableOutcome = ({
  Map<String, UpdateServiceRecord> originals,
  List<String> refused,

  /// Still enabled afterwards, named so the card never claims a full disable.
  List<String> stillEnabled,

  /// Why each refused service stayed enabled: the Win32 code and its name.
  Map<String, String> errors,
});

typedef RestoreOutcome = ({List<String> refused, Map<String, String> errors});

/// Turns all five off, and puts each one back.
class WindowsUpdateApplier {
  const WindowsUpdateApplier(this._services, [this._registry, this._system]);

  final WindowsUpdateServiceControl _services;
  final WindowsUpdateRegistryControl? _registry;

  /// Writes as SYSTEM, for keys an administrator cannot change.
  final WindowsUpdateSystemWriter? _system;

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
    for (final UpdateServiceRecord found in current) {
      bool changed =
          await _services.setStartType(found.name, ServiceStartType.disabled);
      if (!changed) {
        // The SCM refused. The key may still accept it, and SYSTEM may accept
        // what an administrator cannot: refused here, accepted there is a
        // success, with the original value kept for Restore.
        final int? originalStart = await _registry?.readStart(found.name);
        final String? reason = await _writeStart(found.name, _startDisabled);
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
        final String? reason = await _writeStart(found.name, originalStart);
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

  /// Writes `Start`, administrator first and SYSTEM second. Returns null when
  /// the value really changed, or the reason it did not.
  Future<String?> _writeStart(String serviceName, int value) async {
    final WindowsUpdateRegistryControl? registry = _registry;
    final WindowsUpdateSystemWriter? system = _system;
    String? reason =
        registry == null ? 'the registry path is not available' : null;
    if (registry != null) {
      final RegistryWriteOutcome outcome =
          await registry.writeStart(serviceName, value);
      if (outcome.ok) return null;
      reason = outcome.describe();
    }
    if (system == null) return reason;
    final SystemWriteResult result =
        await system.writeStart(serviceName, value);
    if (!result.ok) {
      return reason == null ? result.detail : '$reason; ${result.detail}';
    }
    // The task ran, but only the value proves the write.
    final int? readBack = await registry?.readStart(serviceName);
    return readBack == value ? null : 'the SYSTEM write did not take effect';
  }

  Future<List<String>> _stillEnabled(Set<String> names) async {
    final List<UpdateServiceRecord> current = await _services.readServices();
    final List<String> enabled = <String>[];
    for (final UpdateServiceRecord found in current) {
      if (!names.contains(found.name)) continue;
      if (found.startType != ServiceStartType.disabled) {
        final int? start = await _registry?.readStart(found.name);
        if (start == _startDisabled) continue;
        enabled.add(found.name);
      }
    }
    enabled.sort();
    return enabled;
  }
}
