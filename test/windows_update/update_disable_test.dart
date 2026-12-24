import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/windows_update/domain/entities/windows_update_level.dart';
import 'package:syspulse/features/windows_update/presentation/cubit/windows_update_cubit.dart';

import 'fake_update_dependencies.dart';

/// The disable level is the destructive one: five services are turned off, and
/// Restore has to put each one back exactly as it was found.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('disabling records the original start type of all five services',
      () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.level, WindowsUpdateLevel.servicesDisabled);
    expect(cubit.state.disabledSince, isNotNull);
    expect(services.startTypes.values.toSet(), <ServiceStartType>{
      ServiceStartType.disabled,
    });
    expect(services.running.values.any((bool running) => running), isFalse);
    expect(cubit.state.statusMessage, contains('disabled'));
  });

  test('restore puts every start type back and restarts only what was running',
      () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);
    await cubit.disableServices();

    await cubit.restore();

    expect(services.startTypes, <String, ServiceStartType>{
      'wuauserv': ServiceStartType.manual,
      'UsoSvc': ServiceStartType.automatic,
      'DoSvc': ServiceStartType.manual,
      'BITS': ServiceStartType.automatic,
      'WaaSMedicSvc': ServiceStartType.manual,
    });
    expect(services.running, <String, bool>{
      'wuauserv': false,
      'UsoSvc': true,
      'DoSvc': false,
      'BITS': true,
      'WaaSMedicSvc': false,
    });
    expect(cubit.state.level, WindowsUpdateLevel.active);
  });

  test('disabling twice does not overwrite the recorded originals', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);
    await cubit.disableServices();
    await cubit.disableServices();

    await cubit.restore();

    expect(services.startTypes['UsoSvc'], ServiceStartType.automatic);
    expect(services.startTypes['wuauserv'], ServiceStartType.manual);
  });

  test('restore is idempotent and says there is nothing to restore', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);
    await cubit.disableServices();
    await cubit.restore();
    final int callsAfterFirst = services.calls.length;

    await cubit.restore();

    expect(services.calls.length, callsAfterFirst);
    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.statusMessage!.toLowerCase(),
        contains('nothing to restore'));
  });

  test('restore with nothing changed is a no-op, not an error', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);

    await cubit.restore();

    expect(services.calls, isEmpty);
    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.statusMessage!.toLowerCase(),
        contains('nothing to restore'));
  });

  test('the records survive a restart, so Restore still works after one',
      () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit first =
        await openWindowsUpdate(services: services);
    addTearDown(first.close);
    await first.disableServices();

    final WindowsUpdateCubit second =
        await openWindowsUpdate(services: services);
    addTearDown(second.close);
    expect(second.state.level, WindowsUpdateLevel.servicesDisabled);

    await second.restore();

    expect(services.startTypes['UsoSvc'], ServiceStartType.automatic);
    expect(services.startTypes['BITS'], ServiceStartType.automatic);
  });

  test('without elevation nothing is changed and the page says why', () async {
    final FakeServiceControl services = FakeServiceControl();
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services, elevated: false);
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(services.calls, isEmpty);
    expect(cubit.state.level, WindowsUpdateLevel.active);
    expect(cubit.state.errorMessage!.toLowerCase(), contains('administrator'));
  });

  test('a service Windows refuses to change is named, and Restore still works',
      () async {
    final FakeServiceControl services = FakeServiceControl()
      ..refusing.add('BITS');
    final WindowsUpdateCubit cubit =
        await openWindowsUpdate(services: services);
    addTearDown(cubit.close);

    await cubit.disableServices();

    expect(cubit.state.errorMessage, contains('BITS'));
    expect(services.startTypes['wuauserv'], ServiceStartType.disabled);

    services.refusing.clear();
    await cubit.restore();

    expect(services.startTypes['wuauserv'], ServiceStartType.manual);
  });
}
