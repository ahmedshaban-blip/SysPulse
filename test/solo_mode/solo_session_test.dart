import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_skip.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// Starting a session: what gets frozen, what gets closed, what is refused, and
/// what the app is allowed to say afterwards.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  FakeSoloController machine() => FakeSoloController(<SoloProcess>[
        soloProcess(100, 'brave.exe'),
        soloProcess(102, 'discord.exe'),
        soloProcess(106, 'explorer.exe'),
      ]);

  test('freezing keeps the selection and freezes everything else', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start();

    expect(controller.frozen, <String>{'discord.exe'});
    expect(controller.frozen, isNot(contains('brave.exe')));
    expect(cubit.state.frozenCount, 1);
    expect(cubit.state.session.isActive, isTrue);
  });

  test('a freeze Windows refuses is reported, not silently dropped', () async {
    final FakeSoloController controller = machine();
    controller.freezeFailures.add('discord.exe');
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start();

    expect(cubit.state.session.frozen, isEmpty);
    expect(cubit.state.session.skipped, hasLength(1));
    expect(cubit.state.session.skipped.single.reason, SoloSkipReason.freezeFailed);
    expect(cubit.state.statusMessage, contains('discord.exe'));
  });

  test('selecting a protected app is reported as protected, never frozen',
      () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('explorer.exe');

    await cubit.start();

    expect(controller.frozen, isNot(contains('explorer.exe')));
    expect(
      cubit.state.session.skipped
          .map((SoloSkip s) => s.reason),
      contains(SoloSkipReason.protected),
    );
  });

  test('one control restores everything that was frozen', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.start();
    expect(cubit.state.frozenCount, 2);

    await cubit.restoreAll();

    expect(controller.frozen, isEmpty);
    expect(cubit.state.frozenCount, 0);
    expect(cubit.state.session.isActive, isFalse);
    expect(cubit.state.statusMessage, contains('2'));
  });

  test('close mode does nothing until the user confirms the list', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.setMode(SoloMode.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start();

    expect(controller.closedPids, isEmpty);
    expect(cubit.state.session.closePlan.keys, <String>['discord.exe']);
    expect(cubit.state.session.closePlan['discord.exe'], <int>[102]);
    expect(cubit.state.statusMessage!.toLowerCase(), contains('confirm'));
  });

  test('a confirmed close closes exactly the plan and says it cannot be undone',
      () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.setMode(SoloMode.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start(confirmed: true);

    expect(controller.closedPids, <int>[102]);
    expect(cubit.state.session.closed, <String>{'discord.exe'});
    expect(cubit.state.closedCount, 1);
    expect(cubit.state.statusMessage, contains('cannot be undone'));
  });

  test('a close Windows refuses is reported while the rest still close',
      () async {
    final FakeSoloController controller = FakeSoloController(<SoloProcess>[
      soloProcess(100, 'brave.exe'),
      soloProcess(102, 'discord.exe'),
      soloProcess(103, 'discord.exe'),
    ]);
    controller.closeFailures.add(103);
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.setMode(SoloMode.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start(confirmed: true);

    expect(controller.closedPids, <int>[102]);
    expect(cubit.state.session.skipped.single.reason, SoloSkipReason.closeFailed);
    expect(cubit.state.session.skipped.single.executableName, 'discord.exe');
  });

  test('a child spawned after the start is kept, a new app is not', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');
    await cubit.start();

    controller.processes = <SoloProcess>[
      ...controller.processes,
      soloProcess(200, 'brave_helper.exe', parentPid: 100),
      soloProcess(201, 'spotify.exe'),
    ];
    await cubit.enforce();

    expect(controller.frozen, contains('spotify.exe'));
    expect(controller.frozen, isNot(contains('brave_helper.exe')));
  });

  test('enforcing outside a session touches nothing', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);

    await cubit.enforce();

    expect(controller.frozen, isEmpty);
    expect(controller.closedPids, isEmpty);
  });
}
