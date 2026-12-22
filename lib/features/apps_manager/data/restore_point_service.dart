import 'dart:io';

import '../domain/entities/restore_point_result.dart';
import 'restore_point_scripts.dart';

typedef ProcessRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments,
);

/// Creates a restore point and then proves it exists.
///
/// Windows can accept the checkpoint call and create nothing (one point per 24
/// hours is the common case) while Checkpoint-Computer still exits 0. So the
/// only accepted evidence is a point created at or after the moment this call
/// started. Anything else stops the caller.
class RestorePointService {
  RestorePointService({
    ProcessRunner? runner,
    DateTime Function()? clock,
    Future<void> Function(Duration)? delay,
    bool? isWindows,
  })  : _run = runner ?? _defaultRun,
        _clock = clock ?? DateTime.now,
        _delay = delay ?? Future<void>.delayed,
        _isWindows = isWindows ?? Platform.isWindows;

  static const Duration clockTolerance = Duration(seconds: 5);
  static const int attempts = 4;
  static const Duration pollInterval = Duration(seconds: 5);

  final ProcessRunner _run;
  final DateTime Function() _clock;
  final Future<void> Function(Duration) _delay;
  final bool _isWindows;

  Future<RestorePointResult> createVerified(String description) async {
    if (!_isWindows) {
      return const RestorePointResult(RestorePointOutcome.unsupported);
    }
    final DateTime startedAt = _clock().toUtc();

    final PointQuery before = await _queryPoints();
    if (before.status != PointQueryStatus.ok) {
      return _failureFrom(before);
    }

    await _run('powershell', checkpointArgs(description));

    final DateTime threshold = startedAt.subtract(clockTolerance);
    for (var attempt = 0; attempt < attempts; attempt++) {
      final PointQuery query = await _queryPoints();
      if (query.status != PointQueryStatus.ok) {
        return _failureFrom(query, existing: before.points.length);
      }
      final List<DateTime> fresh = query.points
          .where((DateTime point) => !point.isBefore(threshold))
          .toList()
        ..sort();
      if (fresh.isNotEmpty) {
        return RestorePointResult(
          RestorePointOutcome.created,
          createdAt: fresh.last,
          existingPoints: before.points.length,
        );
      }
      if (attempt < attempts - 1) await _delay(pollInterval);
    }

    return RestorePointResult(
      RestorePointOutcome.notCreated,
      existingPoints: before.points.length,
    );
  }

  RestorePointResult _failureFrom(PointQuery query, {int existing = 0}) {
    return RestorePointResult(
      switch (query.status) {
        PointQueryStatus.disabled => RestorePointOutcome.protectionDisabled,
        PointQueryStatus.unsupported => RestorePointOutcome.unsupported,
        _ => RestorePointOutcome.queryFailed,
      },
      existingPoints: existing,
      detail: query.detail,
    );
  }

  Future<PointQuery> _queryPoints() async {
    try {
      final ProcessResult result = await _run('powershell', queryArgs());
      if (result.exitCode != 0) {
        return PointQuery.failed('exit ${result.exitCode}');
      }
      return parsePointsJson(result.stdout.toString());
    } catch (error) {
      return PointQuery.failed('$error');
    }
  }

  static Future<ProcessResult> _defaultRun(
    String executable,
    List<String> arguments,
  ) =>
      Process.run(executable, arguments, runInShell: false);
}
