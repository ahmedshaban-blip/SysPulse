import '../../../core/windows/protected_system_whitelist.dart';
import '../../../core/windows/win32_process_control_service.dart';
import '../../../core/windows/win32_process_service.dart';
import '../domain/entities/solo_process.dart';
import '../domain/repositories/solo_process_controller.dart';

/// Solo Mode on the real machine: the existing snapshot for the process list,
/// and the existing suspend/resume engine for freezing. No second engine.
class Win32SoloProcessController implements SoloProcessController {
  Win32SoloProcessController({
    required Win32ProcessService processService,
    required Win32ProcessControlService controlService,
  })  : _processes = processService,
        _control = controlService;

  final Win32ProcessService _processes;
  final Win32ProcessControlService _control;

  @override
  Future<List<SoloProcess>> runningProcesses() async {
    final List<RawProcessEntry> raw = await _processes.captureRawProcesses();
    return <SoloProcess>[
      for (final RawProcessEntry entry in raw)
        SoloProcess(
          pid: entry.pid,
          executableName: entry.executableName,
          parentPid: entry.parentPid,
          hasVisibleWindow: entry.hasVisibleWindow,
        ),
    ];
  }

  @override
  Future<bool> freeze(String executableName) async {
    final List<int> pids = await _pidsOf(executableName);
    if (pids.isEmpty) return false;
    try {
      final ProcessControlResult result = _control.setSuspended(
        executableName: executableName,
        pids: pids,
        suspend: true,
      );
      return result.affectedPids > 0;
    } on ProtectedProcessException {
      // A name the safety list refuses is a refusal, not a crash: the session
      // reports it and carries on with the rest.
      return false;
    }
  }

  @override
  Future<Map<String, bool>> freezeAll(List<String> executableNames) async {
    if (executableNames.isEmpty) return <String, bool>{};
    // One snapshot for the whole batch: the pids of every target come from the
    // same read of the machine, then the suspend calls are pure FFI.
    final List<RawProcessEntry> raw = await _processes.captureRawProcesses();
    final Map<String, List<int>> byName = <String, List<int>>{};
    for (final RawProcessEntry entry in raw) {
      byName
          .putIfAbsent(entry.executableName.toLowerCase(), () => <int>[])
          .add(entry.pid);
    }

    final Map<String, bool> results = <String, bool>{};
    for (final String name in executableNames) {
      final List<int> pids = byName[name.toLowerCase()] ?? const <int>[];
      if (pids.isEmpty) {
        results[name] = false;
        continue;
      }
      try {
        final ProcessControlResult result = _control.setSuspended(
          executableName: name,
          pids: pids,
          suspend: true,
        );
        results[name] = result.affectedPids > 0;
      } catch (_) {
        // A name the engine refuses, or a process that exits mid-batch, is one
        // refusal in the result map, never the end of the batch.
        results[name] = false;
      }
    }
    return results;
  }

  @override
  Future<bool> unfreeze(String executableName) async {
    final List<int> pids = await _pidsOf(executableName);
    if (pids.isEmpty) return false;
    try {
      final ProcessControlResult result = _control.setSuspended(
        executableName: executableName,
        pids: pids,
        suspend: false,
      );
      return result.affectedPids > 0;
    } on ProtectedProcessException {
      return false;
    }
  }

  @override
  Future<bool> close(int pid) async {
    final List<RawProcessEntry> raw = await _processes.captureRawProcesses();
    for (final RawProcessEntry entry in raw) {
      if (entry.pid != pid) continue;
      final ProcessControlResult result = _control.setSuspended(
        executableName: entry.executableName,
        pids: <int>[pid],
        suspend: false,
      );
      // Resuming first leaves nothing suspended behind if the kill is refused.
      if (result.affectedPids == 0) return false;
      await _processes.killProcessTree(
        executableName: entry.executableName,
        pids: <int>[pid],
      );
      return true;
    }
    return false;
  }

  Future<List<int>> _pidsOf(String executableName) async {
    final List<RawProcessEntry> raw = await _processes.captureRawProcesses();
    return <int>[
      for (final RawProcessEntry entry in raw)
        if (entry.executableName.toLowerCase() == executableName.toLowerCase())
          entry.pid,
    ];
  }
}
