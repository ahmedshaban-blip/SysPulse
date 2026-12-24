import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/windows_update/data/shared_prefs_windows_update_store.dart';
import 'package:syspulse/features/windows_update/domain/entities/windows_update_level.dart';
import 'package:syspulse/features/windows_update/domain/entities/registry_write_outcome.dart';
import 'package:syspulse/features/windows_update/domain/repositories/windows_update_registry_control.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';

/// Two of the five services cannot be changed through the SCM: Windows refuses
/// the start-type change even elevated. The registry path is the way in, and
/// the card has to say what actually happened.
class FakeRegistry implements WindowsUpdateRegistryControl {
  FakeRegistry({this.refusing = false});

  /// The `Start` value each service has, as the registry holds it.
  final Map<String, int> startValues = <String, int>{
    'DoSvc': 3,
    'WaaSMedicSvc': 3,
  };

  bool refusing;
  final List<String> writes = <String>[];

  @override
  Future<int?> readStart(String serviceName) async => startValues[serviceName];

  @override
  Future<RegistryWriteOutcome> writeStart(
    String serviceName,
    int startValue,
  ) async {
    if (refusing) return const RegistryWriteOutcome.failed(5);
    writes.add('$serviceName:$startValue');
    startValues[serviceName] = startValue;
    return const RegistryWriteOutcome.ok();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<WindowsUpdateCubit> open(
    FakeServiceControl services,
    FakeRegistry registry,
  ) async {
    final WindowsUpdateCubit cubit = WindowsUpdateCubit(
      store: SharedPrefsWindowsUpdateStore(
        await SharedPreferences.getInstance(),
      ),
      services: services,
      isElevated: () => true,
      now: () => DateTime(2026, 12, 24, 9),
      registry: registry,
    );
    await cubit.load();
    return cubit;
  }

  /// The SCM refuses exactly these two, the way Windows does.
  FakeServiceControl refusingTwo() =>
      FakeServiceControl()..refusing.addAll(<String>['DoSvc', 'WaaSMedicSvc']);

  test('a service the SCM refuses is disabled through the registry', () async {
    final FakeServiceControl services = refusingTwo();
    final FakeRegistry registry = FakeRegistry();
    final WindowsUpdateCubit cubit = await open(services, registry);
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(registry.startValues['DoSvc'], 4);
    expect(registry.startValues['WaaSMedicSvc'], 4);
    expect(cubit.state.stillEnabled, isEmpty);
    expect(cubit.state.level, WindowsUpdateLevel.servicesDisabled);
  });

  test('the original Start values are recorded before they are changed',
      () async {
    final FakeRegistry registry = FakeRegistry();
    final WindowsUpdateCubit cubit = await open(refusingTwo(), registry);
    addTearDown(cubit.close);

    await cubit.disableServices();
    registry.refusing = false;
    await cubit.restore();

    expect(registry.startValues['DoSvc'], 3);
    expect(registry.startValues['WaaSMedicSvc'], 3);
  });

  test('when both paths refuse, the card names the service and claims nothing',
      () async {
    final FakeServiceControl services = refusingTwo();
    final FakeRegistry registry = FakeRegistry(refusing: true);
    final WindowsUpdateCubit cubit = await open(services, registry);
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.stillEnabled, <String>['DoSvc', 'WaaSMedicSvc']);
    expect(cubit.state.level, WindowsUpdateLevel.servicesPartiallyDisabled);
    expect(cubit.state.errorMessage, contains('DoSvc'));
    expect(cubit.state.errorMessage, contains('WaaSMedicSvc'));
    expect(cubit.state.statusMessage, contains('3 of 5'));
  });

  test('a full disable is still reported as a full disable', () async {
    final WindowsUpdateCubit cubit =
        await open(FakeServiceControl(), FakeRegistry());
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.level, WindowsUpdateLevel.servicesDisabled);
    expect(cubit.state.stillEnabled, isEmpty);
    expect(cubit.state.statusMessage, isNot(contains('3 of 5')));
  });

  test('restore puts every service back, whatever path changed it', () async {
    final FakeServiceControl services = refusingTwo();
    final FakeRegistry registry = FakeRegistry();
    final WindowsUpdateCubit cubit = await open(services, registry);
    addTearDown(cubit.close);
    await cubit.disableServices();

    services.refusing.clear();
    await cubit.restore();

    expect(services.startTypes['wuauserv'], ServiceStartType.manual);
    expect(services.startTypes['UsoSvc'], ServiceStartType.automatic);
    expect(registry.startValues['DoSvc'], 3);
    expect(registry.startValues['WaaSMedicSvc'], 3);
    expect(cubit.state.level, WindowsUpdateLevel.active);
  });
}
