import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/auto_updater/data/shared_prefs_update_preferences_store.dart';

/// The 24-hour gate only survives a relaunch if the stamps are on disk, so
/// these tests go through the real SharedPreferences store, twice.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const String lastCheckKey = 'syspulse_update_last_check_v1';
  const String snoozeKey = 'syspulse_update_snooze_until_v1';

  Future<SharedPrefsUpdatePreferencesStore> open() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return SharedPrefsUpdatePreferencesStore(prefs);
  }

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('a fresh install has never checked and is not snoozed', () async {
    final SharedPrefsUpdatePreferencesStore store = await open();

    expect(await store.lastCheckAt(), isNull);
    expect(await store.snoozeUntil(), isNull);
    expect(await store.skippedVersions(), isEmpty);
  });

  test('the last check time survives a relaunch', () async {
    final DateTime checkedAt = DateTime(2026, 12, 24, 3, 30);
    await (await open()).saveLastCheckAt(checkedAt);

    // A second instance is a second app launch reading the same disk.
    expect(await (await open()).lastCheckAt(), checkedAt);
  });

  test('a snooze survives a relaunch', () async {
    final DateTime until = DateTime(2026, 12, 31, 3, 30);
    await (await open()).saveSnoozeUntil(until);

    expect(await (await open()).snoozeUntil(), until);
  });

  test('skipped versions accumulate and survive a relaunch', () async {
    final SharedPrefsUpdatePreferencesStore first = await open();
    await first.skipVersion('1.3.0');
    await first.skipVersion('1.3.1');

    final SharedPrefsUpdatePreferencesStore second = await open();
    expect(await second.skippedVersions(), <String>{'1.3.0', '1.3.1'});

    await second.skipVersion('1.3.0');
    expect(await second.skippedVersions(), <String>{'1.3.0', '1.3.1'});
  });

  test('a corrupt stored time reads as never-checked instead of throwing',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      lastCheckKey: 'yesterday-ish',
      snoozeKey: '',
    });

    final SharedPrefsUpdatePreferencesStore store = await open();
    expect(await store.lastCheckAt(), isNull);
    expect(await store.snoozeUntil(), isNull);
  });
}
