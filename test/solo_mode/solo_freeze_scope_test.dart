import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_session.dart';
import 'package:syspulse/features/solo_mode/domain/solo_planner.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// What a freeze session is allowed to touch. Suspending a windowless helper is
/// felt as a stalled machine, so Solo Mode only puts away apps with a window.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const SoloPlanner planner = SoloPlanner();

  SoloSession freezeSession(Set<String> selected) => SoloSession(
        mode: SoloMode.freeze,
        selected: selected,
      );

  test('a windowless process is never a freeze target', () {
    final List<SoloProcess> running = <SoloProcess>[
      SoloProcess(pid: 10, executableName: 'chrome.exe', hasVisibleWindow: true),
      SoloProcess(
        pid: 11,
        executableName: 'SearchIndexer.exe',
        hasVisibleWindow: false,
      ),
      SoloProcess(
        pid: 12,
        executableName: 'backgroundTaskHost.exe',
        hasVisibleWindow: false,
      ),
    ];

    final List<SoloProcess> targets =
        planner.targets(running, freezeSession(<String>{'chrome.exe'}));

    expect(targets, isEmpty);
  });

  test('a windowed app is still frozen when it is not the kept one', () {
    final List<SoloProcess> running = <SoloProcess>[
      SoloProcess(pid: 20, executableName: 'brave.exe', hasVisibleWindow: true),
      SoloProcess(pid: 21, executableName: 'discord.exe', hasVisibleWindow: true),
    ];

    final List<SoloProcess> targets =
        planner.targets(running, freezeSession(<String>{'brave.exe'}));

    expect(targets.map((SoloProcess p) => p.executableName), <String>['discord.exe']);
  });

  test('close mode still ends a windowless process', () {
    final List<SoloProcess> running = <SoloProcess>[
      SoloProcess(
        pid: 30,
        executableName: 'helper.exe',
        hasVisibleWindow: false,
      ),
    ];

    final Map<String, List<int>> plan = planner.closePlan(
      running,
      const SoloSession(mode: SoloMode.close),
    );

    expect(plan['helper.exe'], <int>[30]);
  });

  test('a real session freezes only the windowed apps', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeSoloController controller = FakeSoloController(<SoloProcess>[
      SoloProcess(pid: 100, executableName: 'brave.exe', hasVisibleWindow: true),
      SoloProcess(pid: 101, executableName: 'discord.exe', hasVisibleWindow: true),
      SoloProcess(pid: 102, executableName: 'SearchIndexer.exe', hasVisibleWindow: false),
      SoloProcess(pid: 103, executableName: 'audiodg-helper.exe', hasVisibleWindow: false),
    ]);
    final cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start();

    expect(controller.frozen, <String>{'discord.exe'});
    expect(controller.frozen, isNot(contains('SearchIndexer.exe')));
  });

  test('a run with nothing to freeze says so instead of claiming a session',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final FakeSoloController controller = FakeSoloController(<SoloProcess>[
      // The only windowed app is the one he kept, so there is no target.
      SoloProcess(pid: 200, executableName: 'chrome.exe', hasVisibleWindow: true),
      SoloProcess(pid: 201, executableName: 'SearchIndexer.exe', hasVisibleWindow: false),
    ]);
    final cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('chrome.exe');

    await cubit.start();

    expect(controller.frozen, isEmpty);
    expect(cubit.state.session.isActive, isFalse);
    expect(cubit.state.statusMessage, contains('No other apps with windows'));
  });
}
