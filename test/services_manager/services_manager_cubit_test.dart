import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/services_manager/domain/entities/service_action_result.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/services_manager/domain/repositories/services_repository.dart';
import 'package:syspulse/features/services_manager/presentation/cubit/service_action_kind.dart';
import 'package:syspulse/features/services_manager/presentation/cubit/services_manager_cubit.dart';
import 'package:syspulse/features/services_manager/presentation/cubit/services_manager_state.dart';

class _FakeServicesRepository implements ServicesRepository {
  _FakeServicesRepository(this.services);

  final List<WindowsService> services;
  final List<String> calls = <String>[];
  ServiceActionResult result = const ServiceActionResult.success();
  bool elevated = true;
  bool elevationAccepted = true;
  int listCalls = 0;

  @override
  Future<List<WindowsService>> listServices() async {
    listCalls++;
    return services;
  }

  @override
  Future<ServiceActionResult> start(WindowsService service) async {
    calls.add('start:${service.name}');
    return result;
  }

  @override
  Future<ServiceActionResult> stop(WindowsService service) async {
    calls.add('stop:${service.name}');
    return result;
  }

  @override
  Future<ServiceActionResult> restart(WindowsService service) async {
    calls.add('restart:${service.name}');
    return result;
  }

  @override
  Future<ServiceActionResult> setStartType(
    WindowsService service,
    ServiceStartType startType, {
    required bool delayed,
  }) async {
    calls.add('startup:${service.name}:${startType.name}:$delayed');
    return result;
  }

  @override
  bool isElevated() => elevated;

  @override
  Future<bool> requestElevation() async {
    calls.add('elevate');
    if (elevationAccepted) elevated = true;
    return elevationAccepted;
  }
}

WindowsService _service({
  String name = 'Spooler',
  String displayName = 'Print Spooler',
  String? protectionReason,
}) {
  return WindowsService(
    name: name,
    displayName: displayName,
    runState: ServiceRunState.running,
    startType: ServiceStartType.automatic,
    delayedAutoStart: false,
    logonAs: 'LocalSystem',
    processId: 12,
    binaryPath: r'C:\Windows\System32\spoolsv.exe',
    isDriver: false,
    protectionReason: protectionReason,
  );
}

void main() {
  late _FakeServicesRepository repository;
  late ServicesManagerCubit cubit;

  setUp(() {
    repository = _FakeServicesRepository(<WindowsService>[
      _service(),
      _service(
        name: 'RpcSs',
        displayName: 'Remote Procedure Call',
        protectionReason: 'Kernel broker',
      ),
    ]);
    cubit = ServicesManagerCubit(repository: repository);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load fills the list and reads elevation from the repository', () async {
    await cubit.load();
    expect(cubit.state.services.length, 2);
    expect(cubit.state.isElevated, isTrue);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.loadError, isNull);
  });

  test('a normal service stops and the list refreshes', () async {
    await cubit.load();
    final int before = repository.listCalls;
    await cubit.perform(ServiceActionKind.stop, cubit.state.services.first);

    expect(repository.calls, contains('stop:Spooler'));
    expect(cubit.state.statusMessage, 'Stopped "Print Spooler".');
    expect(cubit.state.errorMessage, isNull);
    expect(repository.listCalls, before + 1);
  });

  test('protected services are refused while Advanced mode is off', () async {
    await cubit.load();
    final WindowsService protectedService =
        cubit.state.services.firstWhere((WindowsService s) => s.isProtected);

    await cubit.perform(ServiceActionKind.stop, protectedService);

    expect(repository.calls, isEmpty);
    expect(cubit.state.errorMessage, contains('protected'));
    expect(cubit.state.isActing, isFalse);
  });

  test('Advanced mode lets a protected action through', () async {
    await cubit.load();
    cubit.setAdvancedMode(true);
    final WindowsService protectedService =
        cubit.state.services.firstWhere((WindowsService s) => s.isProtected);

    await cubit.perform(ServiceActionKind.stop, protectedService);

    expect(repository.calls, contains('stop:RpcSs'));
    expect(cubit.state.errorMessage, isNull);
  });

  test('a refused change reports what Windows said', () async {
    repository.result = const ServiceActionResult(
      ServiceActionOutcome.accessDenied,
      win32Code: 5,
    );
    await cubit.load();

    await cubit.perform(ServiceActionKind.start, cubit.state.services.first);

    expect(cubit.state.errorMessage, contains('denied'));
    expect(cubit.state.statusMessage, isNull);
    expect(cubit.state.busyServiceName, isNull);
  });

  test('startup type changes name the type being applied', () async {
    await cubit.load();

    await cubit.perform(
      ServiceActionKind.startupType,
      cubit.state.services.first,
      startType: ServiceStartType.disabled,
    );

    expect(repository.calls, contains('startup:Spooler:disabled:false'));
    expect(cubit.state.statusMessage, contains('Disabled'));
  });

  test('search and filter are kept in state', () async {
    await cubit.load();
    cubit.setSearchQuery('rpc');
    cubit.setFilter(ServicesFilter.running);

    expect(cubit.state.searchQuery, 'rpc');
    expect(cubit.state.filter, ServicesFilter.running);
    expect(cubit.state.visibleServices.single.name, 'RpcSs');
  });

  test('a cancelled elevation says why the controls stay locked', () async {
    repository.elevated = false;
    repository.elevationAccepted = false;
    await cubit.load();

    await cubit.requestElevation();

    expect(cubit.state.isElevated, isFalse);
    expect(cubit.state.errorMessage, contains('cancelled'));
  });
}
