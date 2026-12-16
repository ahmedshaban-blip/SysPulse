import 'dart:ffi';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../models/process_group.dart';
import '../safety/protected_processes.dart';

// Access rights and formats, spelled out because win32 6.x types these as
// extension types over int.
const PROCESS_ACCESS_RIGHTS _queryLimited = PROCESS_ACCESS_RIGHTS(0x1000); // PROCESS_QUERY_LIMITED_INFORMATION
const PROCESS_ACCESS_RIGHTS _terminateAccess = PROCESS_ACCESS_RIGHTS(0x0001); // PROCESS_TERMINATE
const PROCESS_ACCESS_RIGHTS _suspendResume = PROCESS_ACCESS_RIGHTS(0x0800); // PROCESS_SUSPEND_RESUME
const PROCESS_NAME_FORMAT _win32Path = PROCESS_NAME_FORMAT(0); // PROCESS_NAME_WIN32

const int _maxPids = 4096;
const int _pathChars = 1024;

/// Machine level numbers. Gathered on the calling isolate: three cheap calls.
class MachineStats {
  const MachineStats({
    required this.cpuPercent,
    required this.ramUsedBytes,
    required this.ramTotalBytes,
    required this.diskFreeBytes,
    required this.diskTotalBytes,
  });

  final double cpuPercent;
  final int ramUsedBytes;
  final int ramTotalBytes;
  final int diskFreeBytes;
  final int diskTotalBytes;

  static const MachineStats zero = MachineStats(
    cpuPercent: 0,
    ramUsedBytes: 0,
    ramTotalBytes: 0,
    diskFreeBytes: 0,
    diskTotalBytes: 0,
  );
}

/// What happened to a suspend or resume request. [error] is written for a
/// human: it names the reason Windows gave, rather than saying "failed".
class FreezeOutcome {
  const FreezeOutcome({required this.ok, required this.done, required this.error});

  final bool ok;
  final int done;
  final String? error;

  static const FreezeOutcome refusedNothing =
      FreezeOutcome(ok: false, done: 0, error: 'there was nothing to act on');
}

class ProcessEngine {
  const ProcessEngine._();

  // ntdll, not kernel32: win32 6.4 does not bind these two, and they are the
  // only supported way to suspend every thread of a process in place.
  static final int Function(int)? _ntSuspend = _bindNtdll('NtSuspendProcess');
  static final int Function(int)? _ntResume = _bindNtdll('NtResumeProcess');

  static int Function(int)? _bindNtdll(String name) {
    try {
      final DynamicLibrary ntdll = DynamicLibrary.open('ntdll.dll');
      return ntdll.lookupFunction<Int32 Function(IntPtr), int Function(int)>(name);
    } catch (_) {
      return null;
    }
  }

  /// Suspends every thread in every pid given. Memory stays held: this is not
  /// a kill and it frees nothing.
  static FreezeOutcome suspendProcesses(List<int> pids) => _suspendOrResume(pids, _ntSuspend);

  /// Resumes threads suspended by [suspendProcesses].
  static FreezeOutcome resumeProcesses(List<int> pids) => _suspendOrResume(pids, _ntResume);

  static FreezeOutcome _suspendOrResume(List<int> pids, int Function(int)? call) {
    if (call == null) {
      return const FreezeOutcome(
        ok: false,
        done: 0,
        error: 'ntdll did not expose NtSuspendProcess or NtResumeProcess on this Windows build',
      );
    }
    if (pids.isEmpty) return FreezeOutcome.refusedNothing;

    int done = 0;
    int denied = 0;
    int refused = 0;
    for (final int pid in pids) {
      final Win32Result<HANDLE> opened = OpenProcess(_suspendResume, false, pid);
      if (opened.error.isError || opened.value.address == 0) {
        denied++;
        continue;
      }
      final HANDLE handle = opened.value;
      final int status = call(handle.address);
      if (status == 0) {
        done++;
      } else {
        refused++;
      }
      CloseHandle(handle);
    }

    if (done > 0) {
      return FreezeOutcome(ok: true, done: done, error: null);
    }
    if (denied == pids.length) {
      return FreezeOutcome(
        ok: false,
        done: 0,
        error: 'Windows refused access to ${pids.length == 1 ? 'this process' : 'these processes'}. '
            'It is running as another user, or elevated, so SysPulse cannot open it with the rights it has.',
      );
    }
    return FreezeOutcome(
      ok: false,
      done: 0,
      error: 'the process refused the call ($refused of ${pids.length} answered with an error). '
          'It may be protected by the system.',
    );
  }

  /// Every readable process, sampled in a background isolate so a slow process
  /// cannot drop frames.
  static Future<List<ProcSample>> snapshot() => Isolate.run(_enumerate);

  static int get selfPid => GetCurrentProcessId();

  static MachineStats machineStats() {
    double cpu = 0;
    final Pointer<FILETIME> times = calloc<FILETIME>(3);
    try {
      if (GetSystemTimes(times, times + 1, times + 2).value) {
        final int idle = _fileTime(times);
        final int kernel = _fileTime(times + 1);
        final int user = _fileTime(times + 2);
        final int? prevIdle = _prevIdle;
        final int? prevKernel = _prevKernel;
        final int? prevUser = _prevUser;
        if (prevIdle != null && prevKernel != null && prevUser != null) {
          final int dIdle = idle - prevIdle;
          final int dKernel = kernel - prevKernel;
          final int dUser = user - prevUser;
          final int total = dKernel + dUser;
          if (total > 0) {
            cpu = ((total - dIdle) / total * 100).clamp(0, 100).toDouble();
          }
        }
        _prevIdle = idle;
        _prevKernel = kernel;
        _prevUser = user;
      }
    } finally {
      free(times);
    }

    int ramUsed = 0;
    int ramTotal = 0;
    final Pointer<MEMORYSTATUSEX> mem = calloc<MEMORYSTATUSEX>();
    try {
      mem.ref.dwLength = sizeOf<MEMORYSTATUSEX>();
      if (GlobalMemoryStatusEx(mem).value) {
        ramTotal = mem.ref.ullTotalPhys;
        ramUsed = ramTotal - mem.ref.ullAvailPhys;
      }
    } finally {
      free(mem);
    }

    int diskFree = 0;
    int diskTotal = 0;
    final Pointer<Utf16> root = r'C:\'.toNativeUtf16();
    final Pointer<Uint64> freeBytes = calloc<Uint64>();
    final Pointer<Uint64> totalBytes = calloc<Uint64>();
    try {
      if (GetDiskFreeSpaceEx(PCWSTR(root), nullptr, totalBytes, freeBytes).value) {
        diskFree = freeBytes.value;
        diskTotal = totalBytes.value;
      }
    } finally {
      free(root);
      free(freeBytes);
      free(totalBytes);
    }

    return MachineStats(
      cpuPercent: cpu,
      ramUsedBytes: ramUsed,
      ramTotalBytes: ramTotal,
      diskFreeBytes: diskFree,
      diskTotalBytes: diskTotal,
    );
  }

  /// Terminates every pid given. Returns how many actually died.
  static int killProcesses(List<int> pids) {
    int killed = 0;
    for (final int pid in pids) {
      final Win32Result<HANDLE> opened = OpenProcess(_terminateAccess, false, pid);
      if (opened.error.isError) continue;
      final HANDLE handle = opened.value;
      if (handle.address == 0) continue;
      if (TerminateProcess(handle, 1).value) killed++;
      CloseHandle(handle);
    }
    return killed;
  }

  /// Groups samples by executable and folds in the previous sample to get a
  /// CPU share. [previousCpu] maps pid to its cumulative cpu time, [elapsedUs]
  /// is the wall time since that sample, [cores] normalises to 0..100.
  static List<AppGroup> group(
    List<ProcSample> samples, {
    required Map<int, int> previousCpu,
    required int elapsedUs,
    required int cores,
    required int selfPid,
  }) {
    final Map<String, _GroupAccumulator> acc = <String, _GroupAccumulator>{};
    for (final ProcSample s in samples) {
      final String key = s.exePath.isEmpty ? 'pid:${s.pid}' : s.exePath.toLowerCase();
      final _GroupAccumulator g = acc.putIfAbsent(key, () => _GroupAccumulator(s));
      g.pids.add(s.pid);
      g.workingSet += s.workingSetBytes;
      g.hasWindow = g.hasWindow || s.hasWindow;
      final int? previous = previousCpu[s.pid];
      if (previous != null && elapsedUs > 0) {
        final int delta = s.cpuTime100ns - previous;
        if (delta > 0) g.cpu100ns += delta;
      }
    }

    final List<AppGroup> groups = <AppGroup>[];
    for (final _GroupAccumulator g in acc.values) {
      final double cpuMicros = g.cpu100ns / 10.0;
      final double share = elapsedUs <= 0 ? 0 : cpuMicros / elapsedUs * 100;
      final double normalised = cores <= 0 ? share : share / cores;
      groups.add(
        AppGroup(
          key: g.key,
          exePath: g.exePath,
          name: g.name,
          pids: g.pids,
          workingSetBytes: g.workingSet,
          cpuPercent: normalised.clamp(0, 100).toDouble(),
          hasWindow: g.hasWindow,
          isProtected: isProtectedProcess(
            name: g.name,
            exePath: g.exePath,
            pid: g.pids.first,
            selfPid: selfPid,
          ),
        ),
      );
    }
    return groups;
  }

  static int? _prevIdle;
  static int? _prevKernel;
  static int? _prevUser;
}

class _GroupAccumulator {
  _GroupAccumulator(ProcSample sample)
      : key = sample.exePath.isEmpty ? 'pid:${sample.pid}' : sample.exePath.toLowerCase(),
        exePath = sample.exePath,
        name = sample.name;

  final String key;
  final String exePath;
  final String name;
  final List<int> pids = <int>[];
  int workingSet = 0;
  int cpu100ns = 0;
  bool hasWindow = false;
}

int _fileTime(Pointer<FILETIME> value) =>
    value.ref.dwLowDateTime + (value.ref.dwHighDateTime << 32);

// ---------------------------------------------------------------------------
// Isolate side
// ---------------------------------------------------------------------------

Set<int> _visiblePids = <int>{};
Pointer<Uint32>? _pidScratch;

List<ProcSample> _enumerate() {
  final Pointer<Uint32> pids = calloc<Uint32>(_maxPids);
  final Pointer<Uint32> needed = calloc<Uint32>();
  final List<ProcSample> out = <ProcSample>[];
  try {
    _collectVisiblePids();
    final bool ok = EnumProcesses(pids, _maxPids * sizeOf<Uint32>(), needed).value;
    if (!ok) return out;
    final int count = needed.value ~/ sizeOf<Uint32>();
    for (int i = 0; i < count; i++) {
      final int pid = pids[i];
      if (pid == 0) continue;
      final ProcSample? sample = _sampleProcess(pid);
      if (sample != null) out.add(sample);
    }
  } finally {
    free(pids);
    free(needed);
  }
  return out;
}

void _collectVisiblePids() {
  _visiblePids = <int>{};
  _pidScratch = calloc<Uint32>();
  try {
    final Pointer<NativeFunction<WNDENUMPROC>> callback =
        Pointer.fromFunction<WNDENUMPROC>(_visibleWindowCallback, 1);
    EnumWindows(callback, const LPARAM(0));
  } finally {
    free(_pidScratch!);
    _pidScratch = null;
  }
}

int _visibleWindowCallback(Pointer window, int lParam) {
  final Pointer<Uint32>? scratch = _pidScratch;
  if (scratch == null) return 1;
  final HWND handle = HWND(window);
  if (IsWindowVisible(handle)) {
    scratch.value = 0;
    GetWindowThreadProcessId(handle, scratch);
    final int pid = scratch.value;
    if (pid != 0) _visiblePids.add(pid);
  }
  return 1;
}

ProcSample? _sampleProcess(int pid) {
  final Win32Result<HANDLE> opened = OpenProcess(_queryLimited, false, pid);
  if (opened.error.isError) return null;
  final HANDLE handle = opened.value;
  if (handle.address == 0) return null;

  final Pointer<Utf16> pathBuffer = wsalloc(_pathChars);
  final Pointer<Uint32> pathSize = calloc<Uint32>();
  final Pointer<FILETIME> times = calloc<FILETIME>(4);
  final Pointer<PROCESS_MEMORY_COUNTERS> counters = calloc<PROCESS_MEMORY_COUNTERS>();
  try {
    pathSize.value = _pathChars;
    String path = '';
    if (QueryFullProcessImageName(handle, _win32Path, PWSTR(pathBuffer), pathSize).value) {
      path = pathBuffer.toDartString();
    }

    int cpu = 0;
    if (GetProcessTimes(handle, times, times + 1, times + 2, times + 3).value) {
      cpu = _fileTime(times + 2) + _fileTime(times + 3);
    }

    int workingSet = 0;
    counters.ref.cb = sizeOf<PROCESS_MEMORY_COUNTERS>();
    if (GetProcessMemoryInfo(handle, counters, sizeOf<PROCESS_MEMORY_COUNTERS>()).value) {
      workingSet = counters.ref.WorkingSetSize;
    }

    final String name = path.isEmpty ? 'pid $pid' : path.split(r'\').last;
    return ProcSample(
      pid: pid,
      exePath: path,
      name: name,
      workingSetBytes: workingSet,
      cpuTime100ns: cpu,
      hasWindow: _visiblePids.contains(pid),
    );
  } finally {
    CloseHandle(handle);
    free(pathBuffer);
    free(pathSize);
    free(times);
    free(counters);
  }
}
