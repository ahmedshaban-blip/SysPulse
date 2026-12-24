import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_session.dart';
import 'package:syspulse/features/solo_mode/domain/solo_planner.dart';

import 'fake_solo_dependencies.dart';

/// Close cannot be undone, so the dialog has to name exactly what will go
/// before anything goes. That list is computed here, not in the widget.
void main() {
  const SoloPlanner planner = SoloPlanner();

  final List<SoloProcess> running = <SoloProcess>[
    soloProcess(100, 'brave.exe'),
    soloProcess(101, 'brave.exe'),
    soloProcess(102, 'discord.exe'),
    soloProcess(103, 'discord.exe'),
    soloProcess(104, 'steam.exe'),
    soloProcess(105, 'steamwebhelper.exe', parentPid: 104),
    soloProcess(106, 'explorer.exe'),
  ];

  SoloSession session({
    SoloMode mode = SoloMode.close,
    Set<String> selected = const <String>{},
    Set<String> allowList = const <String>{},
  }) =>
      SoloSession(mode: mode, selected: selected, allowList: allowList);

  test('a freeze session has nothing to close', () {
    final Map<String, List<int>> plan = planner.closePlan(
      running,
      session(mode: SoloMode.freeze),
    );

    expect(plan, isEmpty);
  });

  test('the plan names every app that will close, with its pids', () {
    final Map<String, List<int>> plan = planner.closePlan(
      running,
      session(selected: <String>{'steam.exe'}),
    );

    expect(plan.keys, <String>['brave.exe', 'discord.exe']);
    expect(plan['brave.exe'], <int>[100, 101]);
    expect(plan['discord.exe'], <int>[102, 103]);
  });

  test('a selected app and its children are not in the plan', () {
    final Map<String, List<int>> plan = planner.closePlan(
      running,
      session(selected: <String>{'steam.exe'}),
    );

    expect(plan.containsKey('steam.exe'), isFalse);
    expect(plan.containsKey('steamwebhelper.exe'), isFalse);
  });

  test('an allow-listed app is not in the plan either', () {
    final Map<String, List<int>> plan = planner.closePlan(
      running,
      session(allowList: <String>{'discord.exe'}),
    );

    expect(plan.keys,
        <String>['brave.exe', 'steam.exe', 'steamwebhelper.exe']);
  });

  test('protected processes never appear in the plan', () {
    final Map<String, List<int>> plan = planner.closePlan(running, session());

    expect(plan.containsKey('explorer.exe'), isFalse);
  });

  test('the plan counts add up to what the dialog says', () {
    final Map<String, List<int>> plan = planner.closePlan(running, session());

    final int apps = plan.length;
    final int processes =
        plan.values.fold(0, (int sum, List<int> pids) => sum + pids.length);
    expect(apps, 4);
    expect(processes, 6);
  });

  test('the same machine always produces the same plan', () {
    final Map<String, List<int>> first =
        planner.closePlan(running, session());
    final Map<String, List<int>> second =
        planner.closePlan(running, session());

    expect(first, second);
  });
}
