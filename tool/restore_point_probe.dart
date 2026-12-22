// Feeds the raw output of a real Windows machine through the shipped parser
// and the shipped gate, so we learn whether the code reads reality correctly.
// Run on a Windows runner by .github/workflows/restore-point-probe.yml.

import 'dart:convert';
import 'dart:io';

import 'package:syspulse/features/apps_manager/data/restore_point_scripts.dart';
import 'package:syspulse/features/apps_manager/data/restore_point_service.dart';
import 'package:syspulse/features/apps_manager/domain/entities/restore_point_result.dart';

const List<String> _dumps = <String>[
  'points-before.json',
  'points-after1.json',
  'points-after2.json',
];

Future<void> main(List<String> args) async {
  final String outDir = args.isEmpty ? 'probe-out' : args.first;

  _head('Dart environment');
  _line('Platform.isWindows: ${Platform.isWindows}');
  _line('Version: ${Platform.version}');

  _head('Raw output of the shipped query script (queryArgs)');
  final ProcessResult query = await Process.run('powershell', queryArgs());
  _line('exit: ${query.exitCode}');
  _line('stdout: ${query.stdout.toString().trim()}');
  _line('stderr: ${query.stderr.toString().trim()}');
  final PointQuery parsed = parsePointsJson(query.stdout.toString());
  _line('parsePointsJson -> status=${parsed.status.name} '
      'points=${parsed.points} detail=${parsed.detail}');

  for (final String name in _dumps) {
    _head('parseRestorePointTime over $name');
    final File file = File('$outDir/$name');
    if (!file.existsSync()) {
      _line('missing');
      continue;
    }
    final List<dynamic> items;
    try {
      final dynamic decoded = jsonDecode(file.readAsStringSync());
      items = decoded is List<dynamic>
          ? decoded
          : decoded is Map<String, dynamic>
              ? <dynamic>[decoded]
              : <dynamic>[];
    } catch (error) {
      _line('could not read $name: $error');
      continue;
    }
    _line('points: ${items.length}');
    for (final dynamic item in items) {
      if (item is! Map<String, dynamic>) continue;
      final String created = item['created'] as String? ??
          item['CreationTime']?.toString() ??
          '';
      _line('created raw: "$created" -> ${parseRestorePointTime(created)}');
    }
  }

  _head('Shipped gate: RestorePointService.createVerified, first call');
  final RestorePointResult first =
      await RestorePointService().createVerified('SysPulse probe dart 1');
  _verdict('first', first);

  _head('Shipped gate: RestorePointService.createVerified, second call');
  final RestorePointResult second =
      await RestorePointService().createVerified('SysPulse probe dart 2');
  _verdict('second', second);

  _head('Verdict');
  _line('first call outcome: ${first.outcome.name}');
  _line('second call outcome: ${second.outcome.name}');
}

void _verdict(String label, RestorePointResult result) {
  _line('$label outcome: ${result.outcome.name}');
  _line('$label isVerified: ${result.isVerified}');
  _line('$label createdAt: ${result.createdAt}');
  _line('$label existingPoints: ${result.existingPoints}');
  _line('$label detail: ${result.detail}');
}

void _head(String title) {
  stdout.writeln('');
  stdout.writeln('===== $title =====');
}

void _line(String text) => stdout.writeln(text);
