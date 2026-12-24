import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/auto_updater/presentation/cubit/update_state.dart';

import 'fake_update_dependencies.dart';

void main() {
  test('the app starts idle, with no dialog and no release', () {
    const UpdateState state = UpdateState();

    expect(state.status, UpdateStatus.idle);
    expect(state.release, isNull);
    expect(state.isDialogVisible, isFalse);
  });

  test('only updateAvailable shows the dialog', () {
    const UpdateState checking = UpdateState(status: UpdateStatus.checking);
    final UpdateState available = UpdateState(
      status: UpdateStatus.updateAvailable,
      release: sampleRelease(),
    );
    const UpdateState dismissed = UpdateState(status: UpdateStatus.dismissed);

    expect(checking.isDialogVisible, isFalse);
    expect(available.isDialogVisible, isTrue);
    expect(dismissed.isDialogVisible, isFalse);
  });

  test('copyWith keeps the release until it is cleared', () {
    final UpdateState available = UpdateState(
      status: UpdateStatus.updateAvailable,
      release: sampleRelease(),
    );

    final UpdateState dismissed = available.copyWith(
      status: UpdateStatus.dismissed,
    );
    expect(dismissed.release, isNotNull);
    expect(dismissed.status, UpdateStatus.dismissed);

    final UpdateState cleared = dismissed.copyWith(clearRelease: true);
    expect(cleared.release, isNull);
  });

  test('a snooze deadline is carried in the state and can be cleared', () {
    final DateTime until = DateTime(2026, 12, 31, 3, 30);
    final UpdateState snoozed = UpdateState(
      status: UpdateStatus.dismissed,
      snoozedUntil: until,
    );

    expect(snoozed.copyWith().snoozedUntil, until);
    expect(snoozed.copyWith(clearSnooze: true).snoozedUntil, isNull);
  });

  test('two states with the same facts are equal', () {
    final DateTime until = DateTime(2026, 12, 31, 3, 30);

    expect(
      UpdateState(status: UpdateStatus.dismissed, snoozedUntil: until),
      UpdateState(status: UpdateStatus.dismissed, snoozedUntil: until),
    );
    expect(
      const UpdateState(status: UpdateStatus.dismissed),
      isNot(const UpdateState(status: UpdateStatus.idle)),
    );
  });
}
