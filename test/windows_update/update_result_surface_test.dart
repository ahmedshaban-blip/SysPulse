import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/windows_update/data/shared_prefs_windows_update_store.dart';
import 'package:syspulse/features/windows_update/domain/entities/update_action_outcome.dart';
import 'package:syspulse/features/windows_update/domain/entities/windows_update_level.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';
import 'update_registry_fallback_test.dart' show FakeRegistry;

/// Every Windows Update action reports what it really did: a full result, a
/// partial one that counts the changed services and names the refused ones, or
/// a failure that says why.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<WindowsUpdateCubit> open(
    FakeServiceControl services,
    FakeRegistry registry, {
    bool elevated = true,
  }) async {
    final WindowsUpdateCubit cubit = WindowsUpdateCubit(
      store: SharedPrefsWindowsUpdateStore(
        await SharedPreferences.getInstance(),
      ),
      services: services,
      isElevated: () => elevated,
      now: () => DateTime(2026, 12, 24, 9),
      registry: registry,
    );
    await cubit.load();
    return cubit;
  }

  test('a full disable reports success with the action that ran', () async {
    final WindowsUpdateCubit cubit = await open(
      FakeServiceControl(),
      FakeRegistry(),
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.lastAction, UpdateActionKind.disable);
    expect(cubit.state.lastOutcome, UpdateOutcome.success);
    expect(cubit.state.errorMessage, isNull);
  });

  test('a partial disable counts what changed and names what refused',
      () async {
    final FakeRegistry registry = FakeRegistry(refusing: true);
    final WindowsUpdateCubit cubit = await open(
      FakeServiceControl()..refusing.addAll(<String>['DoSvc', 'WaaSMedicSvc']),
      registry,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.lastOutcome, UpdateOutcome.partial);
    expect(cubit.state.stillEnabled, <String>['DoSvc', 'WaaSMedicSvc']);
    expect(cubit.state.statusMessage, contains('3 of 5'));
    expect(cubit.state.errorMessage, contains('DoSvc'));
  });

  test('a restore that Windows refuses reports failure, not success', () async {
    final WindowsUpdateCubit cubit = await open(
      FakeServiceControl()..refusing.addAll(<String>['wuauserv']),
      FakeRegistry(),
    );
    addTearDown(cubit.close);
    await cubit.disableServices();

    await cubit.restore();

    expect(cubit.state.lastAction, UpdateActionKind.restore);
    expect(cubit.state.lastOutcome, UpdateOutcome.failure);
    expect(cubit.state.errorMessage, contains('wuauserv'));
  });

  test('no action runs without an administrator token', () async {
    final WindowsUpdateCubit cubit = await open(
      FakeServiceControl(),
      FakeRegistry(),
      elevated: false,
    );
    addTearDown(cubit.close);

    await cubit.disableServices();
    await cubit.pauseForWeeks(2);

    expect(cubit.state.lastOutcome, UpdateOutcome.none);
    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.errorMessage, isNotNull);
  });
}
