import 'entities/registry_write_outcome.dart';
import 'repositories/windows_update_key_backup.dart';
import 'repositories/windows_update_registry_control.dart';
import 'repositories/windows_update_system_writer.dart';

/// What one write attempt ended with, and the key copy taken before it.
typedef WriteAttempt = ({String? reason, String? backup});

/// Writes a service's `Start` value, administrator first and SYSTEM second,
/// and keeps a copy of the key on disk before the SYSTEM task touches it.
///
/// The order matters: the two protected keys refuse an administrator write, and
/// the .reg export is the only recovery path that does not depend on SysPulse
/// itself still working.
class UpdateKeyWriter {
  const UpdateKeyWriter(this._registry, this._system, this._backup);

  final WindowsUpdateRegistryControl? _registry;
  final WindowsUpdateSystemWriter? _system;
  final WindowsUpdateKeyBackup? _backup;

  Future<int?> read(String serviceName) async =>
      _registry?.readStart(serviceName);

  /// Null reason means the value really changed.
  Future<WriteAttempt> write(String serviceName, int value) async {
    final WindowsUpdateRegistryControl? registry = _registry;
    final WindowsUpdateSystemWriter? system = _system;
    String? reason =
        registry == null ? 'the registry path is not available' : null;
    if (registry != null) {
      final RegistryWriteOutcome outcome =
          await registry.writeStart(serviceName, value);
      if (outcome.ok) return (reason: null, backup: null);
      reason = outcome.describe();
    }
    if (system == null) return (reason: reason, backup: null);
    final String? backup = await _backup?.exportKey(serviceName);
    final SystemWriteResult result =
        await system.writeStart(serviceName, value);
    if (!result.ok) {
      final String detail =
          reason == null ? result.detail : '$reason; ${result.detail}';
      return (reason: detail, backup: backup);
    }
    // The task ran, but only the value proves the write.
    final int? readBack = await registry?.readStart(serviceName);
    return (
      reason: readBack == value ? null : 'the SYSTEM write did not take effect',
      backup: backup,
    );
  }
}
