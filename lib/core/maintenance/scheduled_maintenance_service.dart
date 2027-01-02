import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

import '../diagnostics/launch_log.dart';
import '../../features/settings/domain/entities/maintenance_interval.dart';
import '../windows/win32_disk_cleaner_service.dart';

/// The only two folders the automatic cleanup is allowed to empty. A manual run
/// from the Disk Cleaner screen can pick more; this one never does.
const Set<String> automaticCleanupTargetIds = <String>{
  'user_temp',
  'windows_temp',
};

/// What a caller that never sets an interval gets: the weekly run the app had
/// before intervals existed.
const MaintenanceInterval defaultCleanupInterval = MaintenanceInterval.weekly;

/// The machine has to be quiet this long before the idle trim may run.
const Duration idlePurgeRequiredIdle = Duration(minutes: 10);

/// And then it stays quiet for this long, so an idle night cannot trim over and
/// over.
const Duration idlePurgeCooldown = Duration(minutes: 30);

/// Whether the temp cleanup should run now. Pure, so the whole schedule is
/// testable without a clock or a disk.
bool isCleanupDue({
  required bool enabled,
  required MaintenanceInterval interval,
  DateTime? lastRunAt,
  required DateTime now,
}) {
  if (!enabled) return false;
  if (lastRunAt == null) return true;
  return !now.isBefore(interval.nextDueAt(lastRunAt));
}

/// Whether the idle RAM trim should run now. Same shape as the weekly check:
/// off means never, and the cooldown is what stops it looping.
bool isIdlePurgeDue({
  required bool enabled,
  required Duration idleFor,
  DateTime? lastPurgeAt,
  required DateTime now,
  Duration requiredIdle = idlePurgeRequiredIdle,
  Duration cooldown = idlePurgeCooldown,
}) {
  if (!enabled) return false;
  if (idleFor < requiredIdle) return false;
  if (lastPurgeAt == null) return true;
  return now.difference(lastPurgeAt) >= cooldown;
}

/// What one automatic cleanup did. `targets` is what it was allowed to touch,
/// so a report can say exactly that.
class MaintenanceRun {
  const MaintenanceRun({
    required this.targets,
    required this.reclaimedBytes,
    required this.deletedFiles,
    required this.skippedLocked,
  });

  final List<String> targets;
  final int reclaimedBytes;
  final int deletedFiles;
  final int skippedLocked;

  double get reclaimedMb => reclaimedBytes / (1024 * 1024);
}

/// How long the user has been away from the keyboard and mouse. Behind an
/// interface so the idle trim can be tested without a desktop.
abstract class IdleSource {
  Duration idleFor();
}

/// The real idle time, from `GetLastInputInfo`.
class Win32IdleSource implements IdleSource {
  Win32IdleSource();

  _GetTickCount64Dart? _tickCount;
  _GetLastInputInfoDart? _lastInput;
  bool _resolved = false;

  void _resolve() {
    if (_resolved) return;
    _resolved = true;
    if (!Platform.isWindows) return;
    try {
      final DynamicLibrary kernel = DynamicLibrary.open('kernel32.dll');
      final DynamicLibrary user = DynamicLibrary.open('user32.dll');
      _tickCount = kernel.lookupFunction<_GetTickCount64Native,
          _GetTickCount64Dart>('GetTickCount64');
      _lastInput = user.lookupFunction<_GetLastInputInfoNative,
          _GetLastInputInfoDart>('GetLastInputInfo');
    } on Object {
      _tickCount = null;
      _lastInput = null;
    }
  }

  @override
  Duration idleFor() {
    _resolve();
    final _GetTickCount64Dart? tickCount = _tickCount;
    final _GetLastInputInfoDart? lastInput = _lastInput;
    if (tickCount == null || lastInput == null) return Duration.zero;
    final Pointer<_LastInputInfo> info = calloc<_LastInputInfo>();
    try {
      info.ref.cbSize = sizeOf<_LastInputInfo>();
      if (lastInput(info) == 0) return Duration.zero;
      final int now = tickCount();
      final int last = info.ref.dwTime;
      if (now <= last) return Duration.zero;
      return Duration(milliseconds: now - last);
    } finally {
      calloc.free(info);
    }
  }
}

typedef _GetTickCount64Native = Uint64 Function();
typedef _GetTickCount64Dart = int Function();
typedef _GetLastInputInfoNative = Int32 Function(Pointer<_LastInputInfo> info);
typedef _GetLastInputInfoDart = int Function(Pointer<_LastInputInfo> info);

/// `LASTINPUTINFO`: the size, then the tick count of the last input. The size
/// field is what Windows validates, so it is set before every call.
final class _LastInputInfo extends Struct {
  @Uint32()
  external int cbSize;

  @Uint32()
  external int dwTime;
}

/// The two automatic jobs the settings screen owns, on one clock.
///
/// It is deliberately narrow: the weekly run empties the user temp folder and
/// the Windows temp folder and nothing else, and the idle run only trims
/// working sets through the RAM optimizer the user already has.
class ScheduledMaintenanceService {
  ScheduledMaintenanceService({
    required Win32DiskCleanerService cleaner,
    required LaunchLog log,
    IdleSource? idle,
    DateTime Function()? now,
    Future<void> Function()? purgeRam,
    void Function(MaintenanceRun run)? onCleanupFinished,
    Duration checkInterval = const Duration(minutes: 1),
  })  : _cleaner = cleaner,
        _log = log,
        _idle = idle ?? Win32IdleSource(),
        _now = now ?? DateTime.now,
        _purgeRam = purgeRam,
        _onCleanupFinished = onCleanupFinished,
        _checkInterval = checkInterval;

  final Win32DiskCleanerService _cleaner;
  final LaunchLog _log;
  final IdleSource _idle;
  final DateTime Function() _now;
  final Future<void> Function()? _purgeRam;
  final void Function(MaintenanceRun run)? _onCleanupFinished;
  final Duration _checkInterval;

  Timer? _timer;
  Timer? _idleTimer;
  bool _running = false;

  /// Where the last run is kept, so the schedule survives a restart.
  DateTime? lastCleanupAt;
  DateTime? lastIdlePurgeAt;

  /// Whether the temp cleanup is switched on and the idle trim is switched on.
  /// The owner sets these from the settings screen; both default to off.
  bool tempCleanupEnabled = false;
  bool idlePurgeEnabled = false;

  /// How often the temp cleanup runs. The screen owns this; weekly is what a
  /// caller that never sets it gets.
  MaintenanceInterval cleanupInterval = defaultCleanupInterval;

  /// Checks now, then every [checkInterval]. The first check is delayed so a
  /// launch is never held up by a cleanup.
  void start({Duration firstCheckDelay = const Duration(minutes: 2)}) {
    _timer?.cancel();
    _idleTimer?.cancel();
    _timer = Timer.periodic(_checkInterval, (_) => checkNow());
    _idleTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => checkIdle(),
    );
    Timer(firstCheckDelay, checkNow);
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _idleTimer?.cancel();
    _idleTimer = null;
  }

  /// Runs the weekly cleanup if it is due. Returns the run, or null when
  /// nothing ran.
  Future<MaintenanceRun?> checkNow() async {
    if (_running) return null;
    final DateTime now = _now();
    if (!isCleanupDue(
      enabled: tempCleanupEnabled,
      interval: cleanupInterval,
      lastRunAt: lastCleanupAt,
      now: now,
    )) {
      return null;
    }
    _running = true;
    try {
      final List<CleanupTargetItem> scanned = await _cleaner.scanAllTargets();
      final List<CleanupTargetItem> allowed = scanned
          .where(
            (CleanupTargetItem item) =>
                automaticCleanupTargetIds.contains(item.id),
          )
          .toList(growable: false);
      if (allowed.isEmpty) {
        await _log.note('maintenance', 'temp folders not found; nothing run');
        return null;
      }
      final DiskCleanupReport report =
          await _cleaner.cleanSelectedTargets(allowed);
      lastCleanupAt = now;
      final MaintenanceRun run = MaintenanceRun(
        targets: allowed
            .map((CleanupTargetItem item) => item.id)
            .toList(growable: false),
        reclaimedBytes: report.reclaimedBytes,
        deletedFiles: report.deletedFilesCount,
        skippedLocked: report.skippedLockedCount,
      );
      await _log.note(
        'maintenance',
        'temp cleanup: ${run.targets.join(', ')} '
            '${run.reclaimedMb.toStringAsFixed(1)} MB '
            '${run.deletedFiles} files',
      );
      _onCleanupFinished?.call(run);
      return run;
    } on Object catch (error) {
      await _log.failure('maintenance', error);
      return null;
    } finally {
      _running = false;
    }
  }

  /// Trims working sets once the machine has been idle long enough, and not
  /// again until the cooldown has passed.
  Future<bool> checkIdle() async {
    final Future<void> Function()? purge = _purgeRam;
    if (purge == null) return false;
    final DateTime now = _now();
    if (!isIdlePurgeDue(
      enabled: idlePurgeEnabled,
      idleFor: _idle.idleFor(),
      lastPurgeAt: lastIdlePurgeAt,
      now: now,
    )) {
      return false;
    }
    lastIdlePurgeAt = now;
    try {
      await purge();
      await _log.note('maintenance', 'idle RAM trim');
      return true;
    } on Object catch (error) {
      await _log.failure('maintenance', error);
      return false;
    }
  }
}
