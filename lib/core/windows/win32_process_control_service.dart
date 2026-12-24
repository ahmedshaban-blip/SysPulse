import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'protected_system_whitelist.dart';

final class _ProcessPowerThrottlingState extends Struct {
  @Uint32()
  external int version;

  @Uint32()
  external int controlMask;

  @Uint32()
  external int stateMask;
}

typedef _SetProcessInformationNative = Int32 Function(
  IntPtr hProcess,
  Int32 processInformationClass,
  Pointer<Void> processInformation,
  Uint32 processInformationSize,
);
typedef _SetProcessInformationDart = int Function(
  int hProcess,
  int processInformationClass,
  Pointer<Void> processInformation,
  int processInformationSize,
);

typedef _SetPriorityClassNative = Int32 Function(
  IntPtr hProcess,
  Uint32 dwPriorityClass,
);
typedef _SetPriorityClassDart = int Function(
  int hProcess,
  int dwPriorityClass,
);

typedef _NtSuspendResumeProcessNative = Int32 Function(IntPtr hProcess);
typedef _NtSuspendResumeProcessDart = int Function(int hProcess);

class ProcessControlResult {
  const ProcessControlResult({
    required this.affectedPids,
    required this.totalPids,
  });

  final int affectedPids;
  final int totalPids;

  bool get anySucceeded => affectedPids > 0;
}

/// Native Win32 Process Execution Controller:
/// - **EcoQoS / Efficiency Mode:** Uses `SetProcessInformation(ProcessPowerThrottling)`
///   plus `SetPriorityClass(IDLE_PRIORITY_CLASS)` (same kernel mechanism as Windows 11
///   Task Manager Efficiency Mode).
/// - **Below-Normal CPU Throttle:** Uses `SetPriorityClass(BELOW_NORMAL_PRIORITY_CLASS)`.
/// - **Suspend / Resume Process:** Uses `ntdll.dll` `NtSuspendProcess` and
///   `NtResumeProcess` to freeze background apps to `0.0% CPU` while preserving
///   all open tabs and state.
class Win32ProcessControlService {
  static const int _processPowerThrottlingClass = 4;
  static const int _powerThrottlingCurrentVersion = 1;
  static const int _powerThrottlingExecutionSpeed = 0x1;

  static const int _idlePriorityClass = 0x00000040;
  static const int _belowNormalPriorityClass = 0x00004000;
  static const int _normalPriorityClass = 0x00000020;

  static const int _processSuspendResume = 0x0800;

  _SetProcessInformationDart? _setProcessInfoFn;
  _SetPriorityClassDart? _setPriorityClassFn;
  _NtSuspendResumeProcessDart? _ntSuspendFn;
  _NtSuspendResumeProcessDart? _ntResumeFn;

  void _ensureBindings() {
    if (!Platform.isWindows) return;
    if (_setPriorityClassFn != null) return;

    final kernel32 = DynamicLibrary.open('kernel32.dll');
    _setPriorityClassFn =
        kernel32.lookupFunction<_SetPriorityClassNative, _SetPriorityClassDart>(
            'SetPriorityClass');

    try {
      _setProcessInfoFn = kernel32.lookupFunction<_SetProcessInformationNative,
          _SetProcessInformationDart>('SetProcessInformation');
    } catch (_) {
      _setProcessInfoFn = null;
    }

    final ntdll = DynamicLibrary.open('ntdll.dll');
    _ntSuspendFn = ntdll.lookupFunction<_NtSuspendResumeProcessNative,
        _NtSuspendResumeProcessDart>('NtSuspendProcess');
    _ntResumeFn = ntdll.lookupFunction<_NtSuspendResumeProcessNative,
        _NtSuspendResumeProcessDart>('NtResumeProcess');
  }

  /// Enables or disables Windows 11 EcoQoS (Efficiency Mode) for all PIDs
  /// belonging to a grouped application.
  ProcessControlResult setEcoQos({
    required String executableName,
    required List<int> pids,
    required bool enable,
  }) {
    ProtectedSystemWhitelist.assertNotProtected(executableName);
    if (!Platform.isWindows || pids.isEmpty) {
      return ProcessControlResult(affectedPids: 0, totalPids: pids.length);
    }

    _ensureBindings();
    final throttleState = calloc<_ProcessPowerThrottlingState>();
    throttleState.ref.version = _powerThrottlingCurrentVersion;
    throttleState.ref.controlMask = _powerThrottlingExecutionSpeed;
    throttleState.ref.stateMask = enable ? _powerThrottlingExecutionSpeed : 0;

    int affected = 0;
    try {
      for (final pid in pids) {
        if (ProtectedSystemWhitelist.isProtected(executableName, pid: pid)) {
          continue;
        }
        final handle = OpenProcess(PROCESS_SET_INFORMATION, FALSE, pid);
        if (handle == 0 || handle == INVALID_HANDLE_VALUE) continue;
        try {
          final prioOk = _setPriorityClassFn!(
                handle,
                enable ? _idlePriorityClass : _normalPriorityClass,
              ) !=
              0;
          bool ecoOk = false;
          if (_setProcessInfoFn != null) {
            ecoOk = _setProcessInfoFn!(
                  handle,
                  _processPowerThrottlingClass,
                  throttleState.cast<Void>(),
                  sizeOf<_ProcessPowerThrottlingState>(),
                ) !=
                0;
          }
          if (prioOk || ecoOk) {
            affected++;
          }
        } finally {
          CloseHandle(handle);
        }
      }
    } finally {
      calloc.free(throttleState);
    }

    return ProcessControlResult(
      affectedPids: affected,
      totalPids: pids.length,
    );
  }

  /// Sets a process group to `BELOW_NORMAL_PRIORITY_CLASS` (or restores to `NORMAL`).
  ProcessControlResult setBelowNormalPriority({
    required String executableName,
    required List<int> pids,
    required bool enable,
  }) {
    ProtectedSystemWhitelist.assertNotProtected(executableName);
    if (!Platform.isWindows || pids.isEmpty) {
      return ProcessControlResult(affectedPids: 0, totalPids: pids.length);
    }

    _ensureBindings();
    int affected = 0;
    for (final pid in pids) {
      if (ProtectedSystemWhitelist.isProtected(executableName, pid: pid)) {
        continue;
      }
      final handle = OpenProcess(PROCESS_SET_INFORMATION, FALSE, pid);
      if (handle == 0 || handle == INVALID_HANDLE_VALUE) continue;
      try {
        final ok = _setPriorityClassFn!(
              handle,
              enable ? _belowNormalPriorityClass : _normalPriorityClass,
            ) !=
            0;
        if (ok) affected++;
      } finally {
        CloseHandle(handle);
      }
    }
    return ProcessControlResult(
      affectedPids: affected,
      totalPids: pids.length,
    );
  }

  /// Suspends (`NtSuspendProcess`) or resumes (`NtResumeProcess`) all PIDs
  /// of a grouped application. Suspended processes consume `0.0% CPU` while
  /// keeping their windows and tabs intact in memory.
  ProcessControlResult setSuspended({
    required String executableName,
    required List<int> pids,
    required bool suspend,
  }) {
    ProtectedSystemWhitelist.assertNotProtected(executableName);
    if (!Platform.isWindows || pids.isEmpty) {
      return ProcessControlResult(affectedPids: 0, totalPids: pids.length);
    }

    _ensureBindings();
    final fn = suspend ? _ntSuspendFn : _ntResumeFn;
    if (fn == null) {
      return ProcessControlResult(affectedPids: 0, totalPids: pids.length);
    }

    int affected = 0;
    for (final pid in pids) {
      if (ProtectedSystemWhitelist.isProtected(executableName, pid: pid)) {
        continue;
      }
      final handle = OpenProcess(_processSuspendResume, FALSE, pid);
      if (handle == 0 || handle == INVALID_HANDLE_VALUE) continue;
      try {
        // NTSTATUS == 0 (STATUS_SUCCESS)
        if (fn(handle) == 0) {
          affected++;
        }
      } finally {
        CloseHandle(handle);
      }
    }

    return ProcessControlResult(
      affectedPids: affected,
      totalPids: pids.length,
    );
  }
}
