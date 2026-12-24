import '../../services_manager/domain/entities/windows_service.dart';
import 'entities/update_service_record.dart';
import 'repositories/windows_update_registry_control.dart';
import 'repositories/windows_update_service_control.dart';

/// What a disable found and what Windows refused, so the cubit can save the
/// record and say what happened.
typedef DisableOutcome = ({
  Map<String, UpdateServiceRecord> originals,
  List<String> refused,

  /// The services that are still enabled after the attempt, named so the card
  /// can say which ones and never claim a full disable that did not happen.
  List<String> stillEnabled,
});

/// The writes themselves, kept out of the cubit: turn all five off, and put
/// each one back the way it was found.
class WindowsUpdateApplier {
  const WindowsUpdateApplier(this._services, [this._registry]);

  final WindowsUpdateServiceControl _services;

  /// Windows refuses a start-type change for some services through the SCM
  /// (DoSvc and WaaSMedicSvc among them), but lets an elevated process write
  /// their `Start` value. This is that path.
  final WindowsUpdateRegistryControl? _registry;

  /// Records how each service looks before the first change, then disables it.
  /// A service that was already recorded keeps its first record, so pressing
  /// Disable twice cannot lose the way back.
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
    for (final UpdateServiceRecord found in current) {
      bool changed =
          await _services.setStartType(found.name, ServiceStartType.disabled);
      if (!changed) {
        // The SCM refused; the registry may not. "Refused here, accepted
        // there" is a success, with the original value kept for Restore.
        final int? originalStart = await _registry?.readStart(found.name);
        final bool written =
            await _registry?.writeStart(found.name, _startDisabled) ?? false;
        if (!written) {
          refused.add(found.name);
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
      }
    }
    return (
      originals: originals,
      refused: refused,
      stillEnabled: await _stillEnabled(originals.keys.toSet()),
    );
  }

  /// Puts every start type back and restarts only what was running before. A
  /// service that was changed through the registry is put back the same way,
  /// with the exact value it had.
  Future<List<String>> restore(
    Map<String, UpdateServiceRecord> originals,
  ) async {
    final List<String> refused = <String>[];
    for (final UpdateServiceRecord found in originals.values) {
      bool changed;
      final int? originalStart = found.originalStart;
      if (originalStart != null) {
        changed =
            await _registry?.writeStart(found.name, originalStart) ?? false;
        if (changed) {
          // Best effort through the SCM too, so Windows' own cache agrees.
          await _services.setStartType(found.name, found.startType);
        }
      } else {
        changed = await _services.setStartType(found.name, found.startType);
      }
      if (!changed) {
        refused.add(found.name);
        continue;
      }
      if (found.wasRunning && !await _services.start(found.name)) {
        refused.add(found.name);
      }
    }
    return refused;
  }

  /// Which of the named services are still enabled, reading the SCM first and
  /// the registry where the SCM cannot say.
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

  static const int _startDisabled = 4;
}
