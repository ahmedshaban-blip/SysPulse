import 'dart:convert';

/// Status of a restore-point query.
enum PointQueryStatus { ok, disabled, unsupported, failed }

/// Restore points as Windows reported them.
class PointQuery {
  const PointQuery(this.status, this.points, this.detail);

  factory PointQuery.ok(List<DateTime> points) =>
      PointQuery(PointQueryStatus.ok, points, null);

  factory PointQuery.disabled(String detail) =>
      PointQuery(PointQueryStatus.disabled, const <DateTime>[], detail);

  factory PointQuery.unsupported(String detail) =>
      PointQuery(PointQueryStatus.unsupported, const <DateTime>[], detail);

  factory PointQuery.failed(String detail) =>
      PointQuery(PointQueryStatus.failed, const <DateTime>[], detail);

  final PointQueryStatus status;
  final List<DateTime> points;
  final String? detail;
}

/// `Checkpoint-Computer` arguments. The description is single-quoted for
/// PowerShell, which doubles the quote as its only escape.
List<String> checkpointArgs(String description) {
  final String safe = description.replaceAll("'", "''");
  return <String>[
    '-NoProfile',
    '-NonInteractive',
    '-WindowStyle',
    'Hidden',
    '-Command',
    "Checkpoint-Computer -Description '$safe' -RestorePointType MODIFY_SETTINGS",
  ];
}

/// Lists restore points as JSON, and reports whether System Protection is off
/// instead of failing silently.
List<String> queryArgs() => const <String>[
      '-NoProfile',
      '-NonInteractive',
      '-WindowStyle',
      'Hidden',
      '-Command',
      r'''
$out = @{ ok = $true; points = @() }
try {
  $points = @(Get-ComputerRestorePoint -ErrorAction Stop)
  $out.points = @($points | ForEach-Object {
    @{ seq = $_.SequenceNumber; created = $(if ($_.CreationTime -is [datetime]) { $_.CreationTime.ToString('o') } else { [string]$_.CreationTime }) }
  })
} catch {
  $msg = $_.Exception.Message
  $out.ok = $false
  $out.reason = $(if ($msg -match 'disabled|not enabled|turned off') { 'disabled' } elseif ($msg -match 'not supported|not available|unsupported') { 'unsupported' } else { 'error' })
  $out.message = $msg
}
$out | ConvertTo-Json -Compress -Depth 5
''',
    ];

/// Reads the JSON the query script prints. Anything unexpected is a failure,
/// never an empty success.
PointQuery parsePointsJson(String raw) {
  final String trimmed = raw.trim();
  if (trimmed.isEmpty) return PointQuery.failed('empty output');
  try {
    final dynamic decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      return PointQuery.failed('unexpected output');
    }
    if (decoded['ok'] != true) {
      final String reason = (decoded['reason'] as String? ?? '').toLowerCase();
      final String message = decoded['message'] as String? ?? 'unknown error';
      return switch (reason) {
        'disabled' => PointQuery.disabled(message),
        'unsupported' => PointQuery.unsupported(message),
        _ => PointQuery.failed(message),
      };
    }
    final dynamic rawPoints = decoded['points'];
    final List<dynamic> items =
        rawPoints is List<dynamic> ? rawPoints : <dynamic>[];
    final points = <DateTime>[];
    for (final dynamic item in items) {
      if (item is! Map<String, dynamic>) continue;
      final DateTime? parsed =
          parseRestorePointTime(item['created'] as String? ?? '');
      if (parsed != null) points.add(parsed.toUtc());
    }
    return PointQuery.ok(points);
  } catch (error) {
    return PointQuery.failed('$error');
  }
}

/// Accepts both shapes Windows can hand back: an ISO-8601 timestamp, and the
/// WMI datetime form `yyyyMMddHHmmss.ffffff+UUU` where the tail is minutes of
/// offset. Anything else is null, which the gate treats as "no evidence".
DateTime? parseRestorePointTime(String raw) {
  final String value = raw.trim();
  if (value.isEmpty) return null;
  final DateTime? iso = DateTime.tryParse(value);
  if (iso != null) return iso;
  final RegExpMatch? match =
      RegExp(r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})\.\d+([+-]\d{3})$')
          .firstMatch(value);
  if (match == null) return null;
  final int? year = int.tryParse(match.group(1)!);
  final int? month = int.tryParse(match.group(2)!);
  final int? day = int.tryParse(match.group(3)!);
  final int? hour = int.tryParse(match.group(4)!);
  final int? minute = int.tryParse(match.group(5)!);
  final int? second = int.tryParse(match.group(6)!);
  final int? offsetMinutes = int.tryParse(match.group(7)!);
  if (year == null ||
      month == null ||
      day == null ||
      hour == null ||
      minute == null ||
      second == null ||
      offsetMinutes == null) {
    return null;
  }
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  return DateTime.utc(year, month, day, hour, minute, second)
      .subtract(Duration(minutes: offsetMinutes));
}
