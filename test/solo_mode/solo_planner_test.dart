import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_action.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_mode.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_session.dart';
import 'package:syspulse/features/solo_mode/domain/solo_planner.dart';

import 'fake_solo_dependencies.dart';

/// Who survives a Solo session and who does not. This is the whole point of the
/// feature, so it is decided in one pure place and tested against trees, not
/// against single processes.
void main() {
  const SoloPlanner planner = SoloPlanner();

  final List<SoloProcess> running = <SoloProcess>[
    soloProcess(100, 'brave.exe'),
    soloProcess(101, 'brave.exe'),
    soloProcess(102, 'discord.exe'),
    soloProcess(103, 'steam.exe'),
    soloProcess(104, 'steamwebhelper.exe', parentPid: 103),
    soloProcess(105, 'chrome.exe'),
    soloProcess(106, 'explorer.exe'),
    soloProcess(4, 'System'),
    soloProcess(900, 'SysPulse.exe'),
  ];

  SoloSession session({
    SoloMode mode = SoloMode.freeze,
    Set<String> selected = const <String>{},
    Set<String> allowList = const <String>{},
  }) =>
      SoloSession(
        mode: mode,
        isActive: true,
        selected: selected,
        allowList: allowList,
      );

  test('a selected app is kept and everything else is frozen by default', () {
    final SoloSession s = session(selected: <String>{'brave.exe'});

    expect(planner.decide(running[0], s, running), SoloAction.keep);
    expect(planner.decide(running[2], s, running), SoloAction.freeze);
    expect(s.mode, SoloMode.freeze);
  });

  test('in close mode the same session closes instead of freezing', () {
    final SoloSession s =
        session(mode: SoloMode.close, selected: <String>{'brave.exe'});

    expect(planner.decide(running[0], s, running), SoloAction.keep);
    expect(planner.decide(running[2], s, running), SoloAction.close);
  });

  test('a child of a selected app is kept, because it is the same app', () {
    final SoloSession s = session(selected: <String>{'steam.exe'});

    expect(planner.decide(running[4], s, running), SoloAction.keep);
  });

  test('a grandchild is kept through the chain', () {
    final List<SoloProcess> tree = <SoloProcess>[
      ...running,
      soloProcess(107, 'helper.exe', parentPid: 104),
    ];
    final SoloSession s = session(selected: <String>{'steam.exe'});

    expect(planner.decide(tree.last, s, tree), SoloAction.keep);
  });

  test('the allow list is separate from the selection', () {
    final SoloSession s = session(allowList: <String>{'chrome.exe'});

    expect(planner.decide(running[5], s, running), SoloAction.keep);
    expect(s.selected, isEmpty);
    expect(planner.decide(running[2], s, running), SoloAction.freeze);
  });

  test('a child of an unselected app is not kept just because of its parent',
      () {
    final SoloSession s = session(selected: <String>{'steam.exe'});

    // steamwebhelper is kept, discord.exe has no selected ancestor.
    expect(planner.decide(running[2], s, running), SoloAction.freeze);
  });

  test('Windows, Explorer and SysPulse itself are never touched', () {
    final SoloSession freeze = session();
    final SoloSession close = session(mode: SoloMode.close);

    for (final int index in <int>[6, 7, 8]) {
      expect(planner.decide(running[index], freeze, running),
          SoloAction.skipProtected, reason: running[index].executableName);
      expect(planner.decide(running[index], close, running),
          SoloAction.skipProtected, reason: running[index].executableName);
    }
  });

  test('selecting a protected app does not make it a target', () {
    final SoloSession s = session(selected: <String>{'explorer.exe'});

    expect(planner.decide(running[6], s, running), SoloAction.skipProtected);
  });

  test('a parent cycle is survived instead of hanging', () {
    final List<SoloProcess> loop = <SoloProcess>[
      soloProcess(1, 'a.exe', parentPid: 2),
      soloProcess(2, 'b.exe', parentPid: 1),
    ];

    expect(
      planner.decide(loop.first, session(selected: <String>{'c.exe'}), loop),
      SoloAction.freeze,
    );
  });

  test('an unknown parent is treated as no parent', () {
    final List<SoloProcess> orphan = <SoloProcess>[
      soloProcess(5, 'orphan.exe', parentPid: 999),
    ];

    expect(
      planner.decide(orphan.single, session(selected: <String>{'a.exe'}), orphan),
      SoloAction.freeze,
    );
  });

  test('the targets are the freeze list, in a stable order', () {
    final SoloSession s = session(selected: <String>{'brave.exe'});

    final List<String> targets = planner
        .targets(running, s)
        .map((SoloProcess p) => '${p.pid}:${p.executableName}')
        .toList();

    expect(targets, <String>[
      '102:discord.exe',
      '103:steam.exe',
      '104:steamwebhelper.exe',
      '105:chrome.exe',
    ]);
  });
}
