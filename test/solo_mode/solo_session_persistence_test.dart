import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// A session that is still running when SysPulse closes must not vanish: the
/// apps it froze stay frozen in Windows, so the app has to come back knowing
/// which ones they were.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  FakeSoloController machine() => FakeSoloController(<SoloProcess>[
        soloProcess(100, 'brave.exe'),
        soloProcess(102, 'discord.exe'),
      ]);

  test('a running session comes back after a restart', () async {
    final SoloModeCubit first = await openSolo(machine());
    addTearDown(first.close);
    await first.toggleSelection('brave.exe');
    await first.start();
    expect(first.state.session.isActive, isTrue);
    expect(first.state.session.frozen, <String>{'discord.exe'});

    // The same disk, a new process: this is what a restart looks like.
    final SoloModeCubit second = await openSolo(machine());
    addTearDown(second.close);

    expect(second.state.session.isActive, isTrue);
    expect(second.state.session.frozen, <String>{'discord.exe'});
    expect(second.state.frozenCount, 1);
  });

  test('Restore after a restart unfreezes what the old session froze', () async {
    final SoloModeCubit first = await openSolo(machine());
    addTearDown(first.close);
    await first.toggleSelection('brave.exe');
    await first.start();

    final FakeSoloController afterRestart = machine();
    final SoloModeCubit second = await openSolo(afterRestart);
    addTearDown(second.close);

    await second.restoreAll();

    expect(second.state.session.isActive, isFalse);
    expect(second.state.session.frozen, isEmpty);
  });

  test('a restored session is gone for good once it is stopped', () async {
    final SoloModeCubit first = await openSolo(machine());
    addTearDown(first.close);
    await first.toggleSelection('brave.exe');
    await first.start();
    await first.restoreAll();

    final SoloModeCubit second = await openSolo(machine());
    addTearDown(second.close);

    expect(second.state.session.isActive, isFalse);
    expect(second.state.session.frozen, isEmpty);
  });
}
