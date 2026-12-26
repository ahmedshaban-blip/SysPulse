import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/solo_protection_catalog.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// What a Solo session costs the machine in process enumerations. Start used to
/// take one snapshot per app; the number below is the guard that it stays one.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('freezing thirty apps takes one snapshot, not thirty', () async {
    final List<SoloProcess> machine = <SoloProcess>[
      for (int i = 0; i < 31; i++) soloProcess(200 + i, 'app$i.exe'),
    ];
    final FakeSoloController controller = FakeSoloController(machine);
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);

    final int before = controller.snapshotCount;
    await cubit.start();

    // One read for the whole batch. The old path read the machine once per
    // target, which is 31 enumerations for the same click.
    expect(controller.snapshotCount - before, 1);
    expect(cubit.state.session.frozen, hasLength(31));
  });

  test('the Windows interface is never a target', () {
    for (final String name in <String>[
      'TextInputHost.exe',
      'ApplicationFrameHost.exe',
      'SearchApp.exe',
      'Widgets.exe',
      'ShellHost.exe',
      'LockApp.exe',
    ]) {
      expect(
        SoloProtectionCatalog.isProtected(
          SoloProcess(pid: 900, executableName: name),
        ),
        isTrue,
        reason: '$name is part of the interface, not an app to put away',
      );
    }
  });

  test('an ordinary app is still free to freeze', () {
    expect(
      SoloProtectionCatalog.isProtected(
        SoloProcess(pid: 901, executableName: 'discord.exe'),
      ),
      isFalse,
    );
  });
}
