import '../../services_manager/domain/entities/windows_service.dart';
import 'entities/update_service_record.dart';
import 'repositories/windows_update_service_control.dart';

/// What a disable found and what Windows refused, so the cubit can save the
/// record and say what happened.
typedef DisableOutcome = ({
  Map<String, UpdateServiceRecord> originals,
  List<String> refused,
});

/// The writes themselves, kept out of the cubit: turn all five off, and put
/// each one back the way it was found.
class WindowsUpdateApplier {
  const WindowsUpdateApplier(this._services);

  final WindowsUpdateServiceControl _services;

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
      final bool changed =
          await _services.setStartType(found.name, ServiceStartType.disabled);
      if (!changed) {
        refused.add(found.name);
        continue;
      }
      if (found.wasRunning && !await _services.stop(found.name)) {
        refused.add(found.name);
      }
    }
    return (originals: originals, refused: refused);
  }

  /// Puts every start type back and restarts only what was running before.
  Future<List<String>> restore(
    Map<String, UpdateServiceRecord> originals,
  ) async {
    final List<String> refused = <String>[];
    for (final UpdateServiceRecord found in originals.values) {
      final bool changed =
          await _services.setStartType(found.name, found.startType);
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
}
