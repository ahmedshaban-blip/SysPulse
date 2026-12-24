import 'dart:ffi';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'protected_system_whitelist.dart';
import 'win32_process_service.dart';

typedef _EmptyWorkingSetNative = Int32 Function(IntPtr hProcess);
typedef _EmptyWorkingSetDart = int Function(int hProcess);

class SystemMemoryStats extends Equatable {
  const SystemMemoryStats({
    required this.totalPhysicalBytes,
    required this.availablePhysicalBytes,
    required this.usedPhysicalBytes,
    required this.usedPercent,
  });

  final int totalPhysicalBytes;
  final int availablePhysicalBytes;
  final int usedPhysicalBytes;
  final double usedPercent;

  double get totalGb => totalPhysicalBytes / (1024 * 1024 * 1024);
  double get usedGb => usedPhysicalBytes / (1024 * 1024 * 1024);
  double get availableGb => availablePhysicalBytes / (1024 * 1024 * 1024);

  @override
  List<Object?> get props => <Object?>[
        totalPhysicalBytes,
        availablePhysicalBytes,
        usedPhysicalBytes,
        usedPercent,
      ];
}

class RamPurgeResult extends Equatable {
  const RamPurgeResult({
    required this.freedBytes,
    required this.trimmedProcessCount,
    required this.beforeUsedPercent,
    required this.afterUsedPercent,
    required this.timestamp,
  });

  final int freedBytes;
  final int trimmedProcessCount;
  final double beforeUsedPercent;
  final double afterUsedPercent;
  final DateTime timestamp;

  double get freedMb => freedBytes / (1024 * 1024);

  @override
  List<Object?> get props => <Object?>[
        freedBytes,
        trimmedProcessCount,
        beforeUsedPercent,
        afterUsedPercent,
        timestamp,
      ];
}

/// Native Win32 `GlobalMemoryStatusEx` & `psapi.dll` (`EmptyWorkingSet`)
/// memory optimizer. Safely trims working sets of non-critical user processes
/// to reclaim standby memory without destabilizing Windows services.
class Win32RamService {
  Win32RamService({required Win32ProcessService processService})
      : _processService = processService;

  final Win32ProcessService _processService;

  _EmptyWorkingSetDart? _emptyWorkingSetFn;

  _EmptyWorkingSetDart? _resolveEmptyWorkingSet() {
    if (!Platform.isWindows) return null;
    if (_emptyWorkingSetFn != null) return _emptyWorkingSetFn;
    final psapi = DynamicLibrary.open('psapi.dll');
    _emptyWorkingSetFn =
        psapi.lookupFunction<_EmptyWorkingSetNative, _EmptyWorkingSetDart>(
            'EmptyWorkingSet');
    return _emptyWorkingSetFn;
  }

  SystemMemoryStats getMemoryStats() {
    if (!Platform.isWindows) {
      return const SystemMemoryStats(
        totalPhysicalBytes: 0,
        availablePhysicalBytes: 0,
        usedPhysicalBytes: 0,
        usedPercent: 0,
      );
    }

    final memStatus = calloc<MEMORYSTATUSEX>();
    memStatus.ref.dwLength = sizeOf<MEMORYSTATUSEX>();

    try {
      if (GlobalMemoryStatusEx(memStatus) == 0) {
        return const SystemMemoryStats(
          totalPhysicalBytes: 0,
          availablePhysicalBytes: 0,
          usedPhysicalBytes: 0,
          usedPercent: 0,
        );
      }

      final total = memStatus.ref.ullTotalPhys;
      final avail = memStatus.ref.ullAvailPhys;
      final used = (total - avail).clamp(0, total);
      final percent = total > 0 ? (used / total) * 100.0 : 0.0;

      return SystemMemoryStats(
        totalPhysicalBytes: total,
        availablePhysicalBytes: avail,
        usedPhysicalBytes: used,
        usedPercent: double.parse(percent.toStringAsFixed(1)),
      );
    } finally {
      calloc.free(memStatus);
    }
  }

  /// Invokes `psapi.dll` `EmptyWorkingSet` across all non-whitelisted user
  /// processes and returns exact reclaimed RAM metrics.
  Future<RamPurgeResult> purgeWorkingSets() async {
    final before = getMemoryStats();
    if (!Platform.isWindows) {
      return RamPurgeResult(
        freedBytes: 0,
        trimmedProcessCount: 0,
        beforeUsedPercent: before.usedPercent,
        afterUsedPercent: before.usedPercent,
        timestamp: DateTime.now(),
      );
    }

    final emptyWorkingSet = _resolveEmptyWorkingSet();
    if (emptyWorkingSet == null) {
      return RamPurgeResult(
        freedBytes: 0,
        trimmedProcessCount: 0,
        beforeUsedPercent: before.usedPercent,
        afterUsedPercent: before.usedPercent,
        timestamp: DateTime.now(),
      );
    }

    final snapshot = await _processService.captureGroupedSnapshot();
    int trimmedCount = 0;

    for (final app in snapshot.groupedApps) {
      if (app.isProtected ||
          ProtectedSystemWhitelist.isProtected(app.executableName)) {
        continue;
      }

      for (final pid in app.pids) {
        if (ProtectedSystemWhitelist.isProtected(app.executableName,
            pid: pid)) {
          continue;
        }
        final handle = OpenProcess(
          PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_SET_QUOTA,
          FALSE,
          pid,
        );
        if (handle != 0 && handle != INVALID_HANDLE_VALUE) {
          try {
            final res = emptyWorkingSet(handle);
            if (res != 0) {
              trimmedCount++;
            }
          } finally {
            CloseHandle(handle);
          }
        }
      }
    }

    // Brief yield so Windows memory manager updates standby page counters
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final after = getMemoryStats();
    final freed = (after.availablePhysicalBytes - before.availablePhysicalBytes)
        .clamp(0, before.totalPhysicalBytes);

    return RamPurgeResult(
      freedBytes: freed,
      trimmedProcessCount: trimmedCount,
      beforeUsedPercent: before.usedPercent,
      afterUsedPercent: after.usedPercent,
      timestamp: DateTime.now(),
    );
  }
}
