import 'package:equatable/equatable.dart';

/// A window in the day when notifications stay quiet. It may wrap past
/// midnight, the start minute is inside it, and the end minute is not.
class QuietHours extends Equatable {
  const QuietHours({
    this.enabled = false,
    this.startMinutes = 0,
    this.endMinutes = 0,
  });

  final bool enabled;

  /// Minutes since local midnight.
  final int startMinutes;
  final int endMinutes;

  bool covers(DateTime at) {
    if (!enabled) return false;
    if (startMinutes == endMinutes) return false;
    final int minutes = at.hour * 60 + at.minute;
    if (startMinutes < endMinutes) {
      return minutes >= startMinutes && minutes < endMinutes;
    }
    // The window runs past midnight.
    return minutes >= startMinutes || minutes < endMinutes;
  }

  @override
  List<Object?> get props => <Object?>[enabled, startMinutes, endMinutes];
}
