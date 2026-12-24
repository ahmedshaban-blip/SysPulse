import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/notifications/domain/entities/quiet_hours.dart';

/// Quiet hours are a window that may wrap past midnight. Getting the edges
/// wrong either silences the user all day or wakes them at 23:00.
void main() {
  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 24, hour, minute);

  test('a window that wraps past midnight covers the late and early hours', () {
    const QuietHours quiet = QuietHours(
      enabled: true,
      startMinutes: 22 * 60,
      endMinutes: 7 * 60,
    );

    expect(quiet.covers(at(23)), isTrue);
    expect(quiet.covers(at(3)), isTrue);
    expect(quiet.covers(at(6, 59)), isTrue);
  });

  test('the end of a wrapping window is open again', () {
    const QuietHours quiet = QuietHours(
      enabled: true,
      startMinutes: 22 * 60,
      endMinutes: 7 * 60,
    );

    expect(quiet.covers(at(7)), isFalse);
    expect(quiet.covers(at(21, 59)), isFalse);
    expect(quiet.covers(at(12)), isFalse);
  });

  test('a window inside one day behaves like a plain range', () {
    const QuietHours quiet = QuietHours(
      enabled: true,
      startMinutes: 9 * 60,
      endMinutes: 17 * 60,
    );

    expect(quiet.covers(at(12)), isTrue);
    expect(quiet.covers(at(8, 59)), isFalse);
    expect(quiet.covers(at(17)), isFalse);
  });

  test('the start minute is inside the window', () {
    const QuietHours quiet = QuietHours(
      enabled: true,
      startMinutes: 22 * 60,
      endMinutes: 7 * 60,
    );

    expect(quiet.covers(at(22)), isTrue);
  });

  test('a disabled window covers nothing, whatever the times say', () {
    const QuietHours quiet = QuietHours(
      enabled: false,
      startMinutes: 22 * 60,
      endMinutes: 7 * 60,
    );

    expect(quiet.covers(at(23)), isFalse);
    expect(quiet.covers(at(3)), isFalse);
  });

  test('a window with the same start and end covers nothing', () {
    const QuietHours quiet = QuietHours(
      enabled: true,
      startMinutes: 600,
      endMinutes: 600,
    );

    expect(quiet.covers(at(10)), isFalse);
  });
}
