import 'entities/heavy_event.dart';

/// The summary's body: heaviest first, each app with the peak it reached.
String buildSummaryBody(
  List<HeavyEvent> events,
  String Function(HeavyEvent event) line,
) {
  final List<HeavyEvent> ordered = events.toList()
    ..sort((HeavyEvent a, HeavyEvent b) {
      final int byCpu = b.cpuPercent.compareTo(a.cpuPercent);
      return byCpu != 0 ? byCpu : b.memoryMb.compareTo(a.memoryMb);
    });
  return ordered.map(line).join('\n');
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
