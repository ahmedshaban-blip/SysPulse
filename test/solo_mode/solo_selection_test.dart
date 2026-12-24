import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_group.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// What the user picked has to still be picked after a restart, and the allow
/// list has to stay a separate list from the selection.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  FakeSoloController machine() => FakeSoloController(<SoloProcess>[
        soloProcess(100, 'brave.exe'),
        soloProcess(101, 'brave.exe'),
        soloProcess(102, 'discord.exe'),
        soloProcess(106, 'explorer.exe'),
      ]);

  test('apps are shown as process groups, one row per app', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    expect(cubit.state.groups.map((SoloGroup g) => g.executableName),
        <String>['brave.exe', 'discord.exe', 'explorer.exe']);
    final SoloGroup brave = cubit.state.groups.first;
    expect(brave.pids, <int>[100, 101]);
  });

  test('a group can be selected and deselected', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    await cubit.toggleSelection('brave.exe');
    expect(cubit.state.session.selected, <String>{'brave.exe'});
    expect(cubit.state.groups.first.isSelected, isTrue);

    await cubit.toggleSelection('brave.exe');
    expect(cubit.state.session.selected, isEmpty);
  });

  test('an app can be added by exe name, with or without the extension',
      () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    await cubit.addExecutable('Steam');
    await cubit.addExecutable('  spotify.exe ');

    expect(cubit.state.session.selected,
        <String>{'steam.exe', 'spotify.exe'});
  });

  test('adding the same app twice changes nothing', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    await cubit.addExecutable('Steam');
    await cubit.addExecutable('steam.EXE');

    expect(cubit.state.session.selected, <String>{'steam.exe'});
  });

  test('an empty name is ignored instead of selecting nothing', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    await cubit.addExecutable('   ');
    await cubit.addExecutable('');

    expect(cubit.state.session.selected, isEmpty);
  });

  test('the allow list does not touch the selection', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    await cubit.addToAllowList('chrome');
    await cubit.toggleSelection('brave.exe');

    expect(cubit.state.session.allowList, <String>{'chrome.exe'});
    expect(cubit.state.session.selected, <String>{'brave.exe'});

    await cubit.removeFromAllowList('chrome');
    expect(cubit.state.session.allowList, isEmpty);
  });

  test('freeze is the mode until the user picks close', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    expect(cubit.state.session.mode, SoloMode.freeze);

    await cubit.setMode(SoloMode.close);
    expect(cubit.state.session.mode, SoloMode.close);
  });

  test('the selection, the allow list and the mode survive a restart',
      () async {
    final SoloModeCubit first = await openSolo(machine());
    addTearDown(first.close);
    await first.toggleSelection('brave.exe');
    await first.addToAllowList('chrome');
    await first.setMode(SoloMode.close);

    final SoloModeCubit second = await openSolo(machine());
    addTearDown(second.close);
    expect(second.state.session.selected, <String>{'brave.exe'});
    expect(second.state.session.allowList, <String>{'chrome.exe'});
    expect(second.state.session.mode, SoloMode.close);
  });

  test('a first run starts with nothing selected and freeze chosen', () async {
    final SoloModeCubit cubit = await openSolo(machine());
    addTearDown(cubit.close);

    expect(cubit.state.session.selected, isEmpty);
    expect(cubit.state.session.allowList, isEmpty);
    expect(cubit.state.session.mode, SoloMode.freeze);
    expect(cubit.state.session.isActive, isFalse);
  });
}
