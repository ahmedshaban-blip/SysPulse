import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/apps_manager/data/restore_point_scripts.dart';
import 'package:syspulse/features/apps_manager/data/restore_point_service.dart';
import 'package:syspulse/features/apps_manager/domain/entities/restore_point_result.dart';

final DateTime _start = DateTime.utc(2026, 12, 22, 12, 0, 0);

String _pointsJson(List<DateTime> points) => jsonEncode(<String, Object>{
      'ok': true,
      'points': points
          .map((DateTime p) => <String, Object>{
                'seq': 1,
                'created': p.toIso8601String(),
              })
          .toList(),
    });

/// Answers the two scripts the service runs: the checkpoint call and the
/// restore-point query. Query answers are served in order.
class _FakePowerShell {
  _FakePowerShell(this.queryAnswers);

  final List<String> queryAnswers;
  int queries = 0;
  int checkpoints = 0;

  Future<ProcessResult> call(String executable, List<String> arguments) async {
    final String script = arguments.last;
    if (script.contains('Checkpoint-Computer')) {
      checkpoints++;
      return ProcessResult(0, 0, '', '');
    }
    final String answer =
        queries < queryAnswers.length ? queryAnswers[queries] : queryAnswers.last;
    queries++;
    return ProcessResult(0, 0, answer, '');
  }
}

RestorePointService _service(_FakePowerShell shell) => RestorePointService(
      runner: shell.call,
      clock: () => _start,
      delay: (Duration _) async {},
      isWindows: true,
    );

void main() {
  test('a new point after the request is what makes it verified', () async {
    final old = DateTime.utc(2026, 12, 20, 9, 0, 0);
    final fresh = DateTime.utc(2026, 12, 22, 12, 0, 8);
    final shell = _FakePowerShell(<String>[
      _pointsJson(<DateTime>[old]),
      _pointsJson(<DateTime>[old, fresh]),
    ]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.created);
    expect(result.createdAt, fresh);
    expect(result.existingPoints, 1);
    expect(shell.checkpoints, 1);
  });

  test('a zero exit with no new point is a failure, not a pass', () async {
    final old = DateTime.utc(2026, 12, 20, 9, 0, 0);
    final shell = _FakePowerShell(<String>[_pointsJson(<DateTime>[old])]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.notCreated);
    expect(result.createdAt, isNull);
    expect(result.existingPoints, 1);
    expect(shell.checkpoints, 1);
  });

  test('a point older than the request does not count', () async {
    final stale = _start.subtract(const Duration(minutes: 3));
    final shell = _FakePowerShell(<String>[
      _pointsJson(<DateTime>[stale]),
      _pointsJson(<DateTime>[stale]),
    ]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.notCreated);
  });

  test('a query that fails is a failure, never a silent pass', () async {
    final shell = _FakePowerShell(<String>['not json at all']);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.queryFailed);
    expect(shell.checkpoints, 0);
  });

  test('a failing query after a successful checkpoint still stops', () async {
    final old = DateTime.utc(2026, 12, 20, 9, 0, 0);
    final shell = _FakePowerShell(<String>[
      _pointsJson(<DateTime>[old]),
      jsonEncode(<String, Object>{'ok': false, 'reason': 'error', 'message': 'boom'}),
    ]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.queryFailed);
    expect(shell.checkpoints, 1);
  });

  test('System Protection being off is named, not swallowed', () async {
    final shell = _FakePowerShell(<String>[
      jsonEncode(<String, Object>{
        'ok': false,
        'reason': 'disabled',
        'message': 'System Restore is disabled on this machine',
      }),
    ]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.protectionDisabled);
    expect(shell.checkpoints, 0);
  });

  test('Windows without System Restore is unsupported, not a query failure',
      () async {
    // Verbatim from a Windows Server 2025 runner.
    final shell = _FakePowerShell(<String>[
      jsonEncode(<String, Object>{
        'ok': false,
        'reason': 'unsupported',
        'message': 'This functionality is not supported on this operating system.',
      }),
    ]);

    final RestorePointResult result = await _service(shell).createVerified('test');

    expect(result.outcome, RestorePointOutcome.unsupported);
    expect(result.detail, contains('not supported'));
    expect(shell.checkpoints, 0);
  });

  test('the query script reports an unsupported OS as unsupported', () {
    final PointQuery query = parsePointsJson(jsonEncode(<String, Object>{
      'ok': false,
      'reason': 'unsupported',
      'message': 'This functionality is not supported on this operating system.',
    }));
    expect(query.status, PointQueryStatus.unsupported);
    expect(query.points, isEmpty);
  });

  test('non-Windows machines report unsupported instead of pretending', () async {
    final service = RestorePointService(isWindows: false);
    final RestorePointResult result = await service.createVerified('test');
    expect(result.outcome, RestorePointOutcome.unsupported);
  });

  test('the WMI datetime shape is read the same way as ISO', () {
    expect(
      parseRestorePointTime('20261222120000.000000+120'),
      DateTime.utc(2026, 12, 22, 10),
    );
    expect(
      parseRestorePointTime('2026-12-22T12:00:00.0000000+02:00'),
      DateTime.utc(2026, 12, 22, 10),
    );
    expect(parseRestorePointTime('garbage'), isNull);
    expect(parseRestorePointTime('20261322120000.000000+000'), isNull);
  });

  test('the query output parser rejects junk and reads real points', () {
    expect(parsePointsJson('').status, PointQueryStatus.failed);
    expect(parsePointsJson('nope').status, PointQueryStatus.failed);
    expect(
      parsePointsJson(jsonEncode(<String, Object>{'ok': true, 'points': <Object>[]}))
          .points,
      isEmpty,
    );
    final PointQuery parsed = parsePointsJson(_pointsJson(<DateTime>[_start]));
    expect(parsed.status, PointQueryStatus.ok);
    expect(parsed.points.single, _start);
  });
}
