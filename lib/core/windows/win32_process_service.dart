import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:equatable/equatable.dart';
import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'protected_system_whitelist.dart';

class RawProcessEntry {
  const RawProcessEntry({
    required this.pid,
    required this.parentPid,
    required this.executableName,
    required this.executablePath,
    required this.workingSetBytes,
    required this.totalCpuTime100Ns,
    required this.hasVisibleWindow,
  });

  final int pid;
  final int parentPid;
  final String executableName;
  final String executablePath;
  final int workingSetBytes;
  final int totalCpuTime100Ns;
  final bool hasVisibleWindow;
}

class GroupedAppProcess extends Equatable {
  const GroupedAppProcess({
    required this.executableName,
    required this.displayName,
    required this.executablePath,
    required this.pids,
    required this.instanceCount,
    required this.totalRamBytes,
    required this.cpuPercent,
    required this.hasVisibleWindow,
    required this.isProtected,
  });

  final String executableName;
  final String displayName;
  final String executablePath;
  final List<int> pids;
  final int instanceCount;
  final int totalRamBytes;
  final double cpuPercent;
  final bool hasVisibleWindow;
  final bool isProtected;

  double get totalRamMb => totalRamBytes / (1024 * 1024);

  bool get isBackgroundOrTray => !hasVisibleWindow && !isProtected;

  @override
  List<Object?> get props => <Object?>[
        executableName,
        displayName,
        executablePath,
        pids,
        instanceCount,
        totalRamBytes,
        cpuPercent,
        hasVisibleWindow,
        isProtected,
      ];
}

class ProcessSnapshotResult {
  const ProcessSnapshotResult({
    required this.groupedApps,
    required this.totalSystemCpuPercent,
    required this.totalProcessCount,
  });

  final List<GroupedAppProcess> groupedApps;
  final double totalSystemCpuPercent;
  final int totalProcessCount;
}

/// Real-time Win32 / FFI Process Enumerator & Process Tree Terminator.
///
/// - Enumerates visible top-level HWNDs (`MainWindowHandle != 0`) on the main
///   isolate (`EnumWindows`) to detect lingering background/tray processes.
/// - Offloads Toolhelp32 snapshot, `GetProcessMemoryInfo`, `GetProcessTimes`,
///   and `QueryFullProcessImageName` to an isolated background worker so UI
///   stays locked at 60 FPS.
class Win32ProcessService {
  Map<int, int> _previousProcessCpuTime = <int, int>{};
  int _previousSystemTotalTime = 0;
  int _previousSystemIdleTime = 0;

  static final Set<int> _visibleWindowPids = <int>{};

  static int _enumWindowsCallback(int hwnd, int lParam) {
    if (IsWindowVisible(hwnd) != 0 && GetWindowTextLength(hwnd) > 0) {
      final pidPtr = calloc<DWORD>();
      try {
        GetWindowThreadProcessId(hwnd, pidPtr);
        if (pidPtr.value > 0) {
          _visibleWindowPids.add(pidPtr.value);
        }
      } finally {
        calloc.free(pidPtr);
      }
    }
    return TRUE;
  }

  Set<int> _collectVisibleWindowPids() {
    if (!Platform.isWindows) return <int>{};
    _visibleWindowPids.clear();
    final callback = Pointer.fromFunction<WNDENUMPROC>(
      _enumWindowsCallback,
      0,
    );
    try {
      EnumWindows(callback, 0);
    } finally {
      callback.close();
    }
    return Set<int>.of(_visibleWindowPids);
  }

  Future<ProcessSnapshotResult> captureGroupedSnapshot() async {
    if (!Platform.isWindows) {
      return const ProcessSnapshotResult(
        groupedApps: <GroupedAppProcess>[],
        totalSystemCpuPercent: 0,
        totalProcessCount: 0,
      );
    }

    final visiblePids = _collectVisibleWindowPids();
    final rawPayload = await Isolate.run(
      () => _captureRawInIsolate(visiblePids),
    );

    final systemIdleDelta =
        rawPayload.systemIdleTime100Ns - _previousSystemIdleTime;
    final systemTotalDelta =
        rawPayload.systemTotalTime100Ns - _previousSystemTotalTime;

    double systemCpuPercent = 0.0;
    if (_previousSystemTotalTime > 0 && systemTotalDelta > 0) {
      final busyDelta = systemTotalDelta - systemIdleDelta;
      systemCpuPercent =
          ((busyDelta / systemTotalDelta) * 100.0).clamp(0.0, 100.0);
    }

    _previousSystemIdleTime = rawPayload.systemIdleTime100Ns;
    _previousSystemTotalTime = rawPayload.systemTotalTime100Ns;

    final nextCpuMap = <int, int>{};
    final groupedMap = <String, _MutableAppGroup>{};

    for (final proc in rawPayload.processes) {
      nextCpuMap[proc.pid] = proc.totalCpuTime100Ns;

      double procCpuPercent = 0.0;
      final prevProcTime = _previousProcessCpuTime[proc.pid];
      if (prevProcTime != null && systemTotalDelta > 0) {
        final procDelta = proc.totalCpuTime100Ns - prevProcTime;
        if (procDelta > 0) {
          procCpuPercent =
              ((procDelta / systemTotalDelta) * 100.0).clamp(0.0, 100.0);
        }
      }

      final key = proc.executableName.toLowerCase();
      final group = groupedMap.putIfAbsent(
        key,
        () => _MutableAppGroup(
          executableName: proc.executableName,
          displayName: _formatDisplayName(proc.executableName),
          executablePath: proc.executablePath,
        ),
      );

      if (group.executablePath.isEmpty && proc.executablePath.isNotEmpty) {
        group.executablePath = proc.executablePath;
      }
      group.pids.add(proc.pid);
      group.totalRamBytes += proc.workingSetBytes;
      group.cpuPercent += procCpuPercent;
      if (proc.hasVisibleWindow) {
        group.hasVisibleWindow = true;
      }
    }

    _previousProcessCpuTime = nextCpuMap;

    final groupedList = groupedMap.values.map((group) {
      return GroupedAppProcess(
        executableName: group.executableName,
        displayName: group.displayName,
        executablePath: group.executablePath,
        pids: List<int>.unmodifiable(group.pids),
        instanceCount: group.pids.length,
        totalRamBytes: group.totalRamBytes,
        cpuPercent: double.parse(group.cpuPercent.toStringAsFixed(1)),
        hasVisibleWindow: group.hasVisibleWindow,
        isProtected: ProtectedSystemWhitelist.isProtected(
          group.executableName,
          pid: group.pids.isNotEmpty ? group.pids.first : null,
        ),
      );
    }).toList()
      ..sort((a, b) => b.totalRamBytes.compareTo(a.totalRamBytes));

    return ProcessSnapshotResult(
      groupedApps: groupedList,
      totalSystemCpuPercent: double.parse(systemCpuPercent.toStringAsFixed(1)),
      totalProcessCount: rawPayload.processes.length,
    );
  }

  /// Terminates an entire application process tree cleanly using Win32
  /// `TerminateProcess` and `taskkill /F /T`.
  Future<void> killProcessTree({
    required String executableName,
    required List<int> pids,
  }) async {
    ProtectedSystemWhitelist.assertNotProtected(executableName);
    for (final pid in pids) {
      ProtectedSystemWhitelist.assertNotProtected(executableName, pid: pid);
    }

    if (!Platform.isWindows) return;

    // 1. Force terminate process tree by image name via taskkill /F /T
    await Process.run(
      'taskkill',
      <String>['/F', '/T', '/IM', executableName],
      runInShell: false,
    );

    // 2. Direct Win32 TerminateProcess sweep for any remaining child PIDs
    for (final pid in pids) {
      final handle = OpenProcess(PROCESS_TERMINATE, FALSE, pid);
      if (handle != 0 && handle != INVALID_HANDLE_VALUE) {
        try {
          TerminateProcess(handle, 1);
        } finally {
          CloseHandle(handle);
        }
      }
    }
  }

  /// Terminates a single PID if not protected (used by Watchdog blocker).
  void terminateSinglePid(int pid, String executableName) {
    ProtectedSystemWhitelist.assertNotProtected(executableName, pid: pid);
    final handle = OpenProcess(PROCESS_TERMINATE, FALSE, pid);
    if (handle != 0 && handle != INVALID_HANDLE_VALUE) {
      try {
        TerminateProcess(handle, 1);
      } finally {
        CloseHandle(handle);
      }
    }
  }

  static String _formatDisplayName(String exeName) {
    final cleaned = exeName.endsWith('.exe') || exeName.endsWith('.EXE')
        ? exeName.substring(0, exeName.length - 4)
        : exeName;
    if (cleaned.isEmpty) return exeName;
    return cleaned[0].toUpperCase() + cleaned.substring(1);
  }

  static _IsolateRawPayload _captureRawInIsolate(Set<int> visiblePids) {
    final idleTimePtr = calloc<FILETIME>();
    final kernelTimePtr = calloc<FILETIME>();
    final userTimePtr = calloc<FILETIME>();

    int systemIdle100Ns = 0;
    int systemTotal100Ns = 0;

    try {
      if (GetSystemTimes(idleTimePtr, kernelTimePtr, userTimePtr) != 0) {
        systemIdle100Ns = _fileTimeToInt(idleTimePtr.ref);
        final kernel = _fileTimeToInt(kernelTimePtr.ref);
        final user = _fileTimeToInt(userTimePtr.ref);
        // On Windows, GetSystemTimes kernelTime includes idleTime.
        systemTotal100Ns = kernel + user;
      }
    } finally {
      calloc.free(idleTimePtr);
      calloc.free(kernelTimePtr);
      calloc.free(userTimePtr);
    }

    final snapshot = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snapshot == INVALID_HANDLE_VALUE) {
      return _IsolateRawPayload(
        processes: const <RawProcessEntry>[],
        systemIdleTime100Ns: systemIdle100Ns,
        systemTotalTime100Ns: systemTotal100Ns,
      );
    }

    final pe32 = calloc<PROCESSENTRY32>();
    pe32.ref.dwSize = sizeOf<PROCESSENTRY32>();

    final pmc = calloc<PROCESS_MEMORY_COUNTERS>();
    pmc.ref.cb = sizeOf<PROCESS_MEMORY_COUNTERS>();

    final pCreation = calloc<FILETIME>();
    final pExit = calloc<FILETIME>();
    final pKernel = calloc<FILETIME>();
    final pUser = calloc<FILETIME>();

    const maxPathChars = 1024;
    final pathBuffer = wsalloc(maxPathChars);
    final pathSizePtr = calloc<DWORD>();

    final processes = <RawProcessEntry>[];

    try {
      if (Process32First(snapshot, pe32) != 0) {
        do {
          final pid = pe32.ref.th32ProcessID;
          final parentPid = pe32.ref.th32ParentProcessID;
          final exeName = pe32.ref.szExeFile;

          if (pid == 0 || exeName.isEmpty) continue;

          int workingSetBytes = 0;
          int procCpuTime = 0;
          String exePath = '';

          final hProcess = OpenProcess(
            PROCESS_QUERY_LIMITED_INFORMATION | PROCESS_VM_READ,
            FALSE,
            pid,
          );

          if (hProcess != 0 && hProcess != INVALID_HANDLE_VALUE) {
            try {
              if (GetProcessMemoryInfo(
                    hProcess,
                    pmc,
                    sizeOf<PROCESS_MEMORY_COUNTERS>(),
                  ) !=
                  0) {
                workingSetBytes = pmc.ref.WorkingSetSize;
              }

              if (GetProcessTimes(
                    hProcess,
                    pCreation,
                    pExit,
                    pKernel,
                    pUser,
                  ) !=
                  0) {
                procCpuTime =
                    _fileTimeToInt(pKernel.ref) + _fileTimeToInt(pUser.ref);
              }

              pathSizePtr.value = maxPathChars;
              if (QueryFullProcessImageName(
                    hProcess,
                    0,
                    pathBuffer,
                    pathSizePtr,
                  ) !=
                  0) {
                exePath = pathBuffer.toDartString();
              }
            } finally {
              CloseHandle(hProcess);
            }
          }

          processes.add(
            RawProcessEntry(
              pid: pid,
              parentPid: parentPid,
              executableName: exeName,
              executablePath: exePath,
              workingSetBytes: workingSetBytes,
              totalCpuTime100Ns: procCpuTime,
              hasVisibleWindow: visiblePids.contains(pid),
            ),
          );
        } while (Process32Next(snapshot, pe32) != 0);
      }
    } finally {
      CloseHandle(snapshot);
      calloc.free(pe32);
      calloc.free(pmc);
      calloc.free(pCreation);
      calloc.free(pExit);
      calloc.free(pKernel);
      calloc.free(pUser);
      free(pathBuffer);
      calloc.free(pathSizePtr);
    }

    return _IsolateRawPayload(
      processes: processes,
      systemIdleTime100Ns: systemIdle100Ns,
      systemTotalTime100Ns: systemTotal100Ns,
    );
  }

  static int _fileTimeToInt(FILETIME ft) {
    return (ft.dwHighDateTime << 32) | (ft.dwLowDateTime & 0xFFFFFFFF);
  }
}

class _IsolateRawPayload {
  const _IsolateRawPayload({
    required this.processes,
    required this.systemIdleTime100Ns,
    required this.systemTotalTime100Ns,
  });

  final List<RawProcessEntry> processes;
  final int systemIdleTime100Ns;
  final int systemTotalTime100Ns;
}

class _MutableAppGroup {
  _MutableAppGroup({
    required this.executableName,
    required this.displayName,
    required this.executablePath,
  });

  final String executableName;
  final String displayName;
  String executablePath;
  final List<int> pids = <int>[];
  int totalRamBytes = 0;
  double cpuPercent = 0.0;
  bool hasVisibleWindow = false;
}
