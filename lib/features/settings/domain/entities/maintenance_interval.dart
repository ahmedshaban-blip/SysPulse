import 'package:equatable/equatable.dart';

/// The unit a cleanup interval is counted in.
enum MaintenanceIntervalUnit { minutes, hours, days, weeks, months }

/// How often the scheduled temp cleanup runs: a number and a unit.
///
/// The arithmetic lives here, pure, so the month edges that bite later are
/// covered by tests rather than discovered on the 31st.
class MaintenanceInterval extends Equatable {
  const MaintenanceInterval(this.value, this.unit);

  /// The number of [unit]s between two runs.
  final int value;
  final MaintenanceIntervalUnit unit;

  static const MaintenanceInterval every15Minutes =
      MaintenanceInterval(15, MaintenanceIntervalUnit.minutes);
  static const MaintenanceInterval every30Minutes =
      MaintenanceInterval(30, MaintenanceIntervalUnit.minutes);
  static const MaintenanceInterval hourly =
      MaintenanceInterval(1, MaintenanceIntervalUnit.hours);
  static const MaintenanceInterval daily =
      MaintenanceInterval(1, MaintenanceIntervalUnit.days);
  static const MaintenanceInterval weekly =
      MaintenanceInterval(1, MaintenanceIntervalUnit.weeks);
  static const MaintenanceInterval monthly =
      MaintenanceInterval(1, MaintenanceIntervalUnit.months);

  /// The choices the screen offers, in the order it offers them.
  static const List<MaintenanceInterval> presets = <MaintenanceInterval>[
    every15Minutes,
    every30Minutes,
    hourly,
    daily,
    weekly,
    monthly,
  ];

  /// The bounds a value may take, per unit. They keep a minute interval from
  /// turning the cleanup into a loop and a month interval from being nonsense.
  static int minValue(MaintenanceIntervalUnit unit) {
    switch (unit) {
      case MaintenanceIntervalUnit.minutes:
        return 5;
      case MaintenanceIntervalUnit.hours:
        return 1;
      case MaintenanceIntervalUnit.days:
        return 1;
      case MaintenanceIntervalUnit.weeks:
        return 1;
      case MaintenanceIntervalUnit.months:
        return 1;
    }
  }

  static int maxValue(MaintenanceIntervalUnit unit) {
    switch (unit) {
      case MaintenanceIntervalUnit.minutes:
        return 1440;
      case MaintenanceIntervalUnit.hours:
        return 168;
      case MaintenanceIntervalUnit.days:
        return 365;
      case MaintenanceIntervalUnit.weeks:
        return 52;
      case MaintenanceIntervalUnit.months:
        return 12;
    }
  }

  /// A number a person typed, brought into the range its unit allows.
  static int clampValue(int raw, MaintenanceIntervalUnit unit) {
    final int min = minValue(unit);
    final int max = maxValue(unit);
    if (raw < min) return min;
    if (raw > max) return max;
    return raw;
  }

  /// The same interval with its number clamped, so a stored value written by
  /// another build can never run at a speed this one does not allow.
  MaintenanceInterval clamped() =>
      MaintenanceInterval(clampValue(value, unit), unit);

  /// Whether this is one of the presets, which is what decides whether the
  /// screen shows the custom row.
  bool get isPreset =>
      presets.any((MaintenanceInterval p) => p.value == value && p.unit == unit);

  /// When the next run is due, counted from the last one.
  ///
  /// Months are calendar months, not thirty days: a run on the 31st lands on
  /// the last day of a shorter month instead of spilling into the next one, and
  /// the 29th of February is handled the same way.
  DateTime nextDueAt(DateTime lastRunAt) {
    switch (unit) {
      case MaintenanceIntervalUnit.minutes:
        return lastRunAt.add(Duration(minutes: value));
      case MaintenanceIntervalUnit.hours:
        return lastRunAt.add(Duration(hours: value));
      case MaintenanceIntervalUnit.days:
        return lastRunAt.add(Duration(days: value));
      case MaintenanceIntervalUnit.weeks:
        return lastRunAt.add(Duration(days: 7 * value));
      case MaintenanceIntervalUnit.months:
        return _addMonths(lastRunAt, value);
    }
  }

  /// The same day [months] later, clamped to the last day of that month.
  static DateTime _addMonths(DateTime from, int months) {
    final int monthIndex = from.month - 1 + months;
    final int year = from.year + monthIndex ~/ 12;
    final int month = monthIndex % 12 + 1;
    final int lastDay = DateTime(year, month + 1, 0).day;
    final int day = from.day <= lastDay ? from.day : lastDay;
    return DateTime(
      year,
      month,
      day,
      from.hour,
      from.minute,
      from.second,
      from.millisecond,
      from.microsecond,
    );
  }

  /// How this interval is stored: `value:unit`, so a name that changes in code
  /// cannot silently re-read as another unit.
  String get storageValue => '$value:${unit.name}';

  /// Reads [storageValue]. Anything that is not that shape returns null, so the
  /// caller decides what to fall back to.
  static MaintenanceInterval? tryParse(String? raw) {
    if (raw == null) return null;
    final int colon = raw.indexOf(':');
    if (colon <= 0 || colon == raw.length - 1) return null;
    final int? value = int.tryParse(raw.substring(0, colon));
    if (value == null) return null;
    final String name = raw.substring(colon + 1);
    for (final MaintenanceIntervalUnit unit in MaintenanceIntervalUnit.values) {
      if (unit.name == name) {
        return MaintenanceInterval(clampValue(value, unit), unit);
      }
    }
    return null;
  }

  @override
  List<Object?> get props => <Object?>[value, unit];

  @override
  String toString() => storageValue;
}
