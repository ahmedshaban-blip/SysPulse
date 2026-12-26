import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_skip.dart';
import 'package:syspulse/features/solo_mode/presentation/cubit/solo_mode_cubit.dart';

import 'fake_solo_dependencies.dart';

/// What Start does when the machine fights back. The bug this covers: one
/// refusal inside the freeze loop used to abort the whole session, freeze
/// nothing, and report it as "Could not read the running apps".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  FakeSoloController machine() => FakeSoloController(<SoloProcess>[
        soloProcess(100, 'brave.exe'),
        soloProcess(102, 'discord.exe'),
        soloProcess(104, 'slack.exe'),
        soloProcess(106, 'explorer.exe'),
      ]);

  test('one app the engine throws on does not end the session', () async {
    final FakeSoloController controller = machine();
    controller.freezeThrows.add('discord.exe');
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    await cubit.toggleSelection('brave.exe');

    await cubit.start();

    // The other app was still frozen, and the session is live.
    expect(controller.frozen, contains('slack.exe'));
    expect(cubit.state.session.frozen, contains('slack.exe'));
    expect(cubit.state.session.isActive, isTrue);
    // The refusal is named, not turned into a read failure.
    expect(
      cubit.state.session.skipped
          .where((SoloSkip s) => s.reason == SoloSkipReason.freezeFailed)
          .map((SoloSkip s) => s.executableName),
      contains('discord.exe'),
    );
    expect(cubit.state.statusMessage, isNot(contains('Could not read')));
    expect(cubit.state.statusMessage, contains('discord.exe'));
  });

  test('a machine that cannot be read still says so, once', () async {
    final FakeSoloController controller = machine();
    final SoloModeCubit cubit = await openSolo(controller);
    addTearDown(cubit.close);
    controller.readThrows = true;

    await cubit.start();

    expect(cubit.state.isBusy, isFalse);
    expect(
      cubit.state.statusMessage,
      'Could not read the running apps. Press Refresh and try again.',
    );
    expect(cubit.state.session.isActive, isFalse);
  });
}
