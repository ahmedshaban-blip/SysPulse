import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/services_manager/presentation/cubit/services_manager_state.dart';

WindowsService _service({
  required String name,
  required String displayName,
  ServiceRunState runState = ServiceRunState.running,
  ServiceStartType startType = ServiceStartType.automatic,
  String binaryPath = r'C:\Windows\System32\svchost.exe',
  String logonAs = 'LocalSystem',
  String? protectionReason,
}) {
  return WindowsService(
    name: name,
    displayName: displayName,
    runState: runState,
    startType: startType,
    delayedAutoStart: false,
    logonAs: logonAs,
    processId: 100,
    binaryPath: binaryPath,
    isDriver: false,
    protectionReason: protectionReason,
  );
}

final List<WindowsService> _services = <WindowsService>[
  _service(name: 'Spooler', displayName: 'Print Spooler'),
  _service(
    name: 'braveupdate',
    displayName: 'Brave Update Service',
    binaryPath: r'C:\Program Files\BraveSoftware\Update\braveupdate.exe',
  ),
  _service(
    name: 'wuauserv',
    displayName: 'Windows Update',
    runState: ServiceRunState.stopped,
    startType: ServiceStartType.manual,
    protectionReason: 'Servicing',
  ),
  _service(
    name: 'RpcSs',
    displayName: 'Remote Procedure Call',
    protectionReason: 'Broker',
  ),
];

ServicesManagerState _state({
  ServicesFilter filter = ServicesFilter.all,
  String query = '',
}) {
  return ServicesManagerState(services: _services, filter: filter, searchQuery: query);
}

void main() {
  test('counts summarise the whole list, not the filtered view', () {
    final ServicesManagerState state = _state();
    expect(state.runningCount, 3);
    expect(state.automaticCount, 3);
    expect(state.thirdPartyCount, 1);
    expect(state.protectedCount, 2);
  });

  test('running filter drops stopped services', () {
    final names = _state(filter: ServicesFilter.running)
        .visibleServices
        .map((WindowsService s) => s.name)
        .toList();
    expect(names, contains('Spooler'));
    expect(names, isNot(contains('wuauserv')));
  });

  test('automatic filter keeps only automatic starts', () {
    final names = _state(filter: ServicesFilter.automatic)
        .visibleServices
        .map((WindowsService s) => s.name)
        .toList();
    expect(names, isNot(contains('wuauserv')));
    expect(names, contains('RpcSs'));
  });

  test('third-party filter excludes binaries under Windows', () {
    final names = _state(filter: ServicesFilter.thirdParty)
        .visibleServices
        .map((WindowsService s) => s.name)
        .toList();
    expect(names, <String>['braveupdate']);
  });

  test('search matches internal name, display name and logon account', () {
    expect(_state(query: 'spool').visibleServices.single.name, 'Spooler');
    expect(_state(query: 'brave update').visibleServices.single.name, 'braveupdate');
    expect(_state(query: 'localsystem').visibleServices.length, 4);
    expect(_state(query: 'nothing-here').visibleServices, isEmpty);
  });

  test('sections keep protected services in their own block, at the end', () {
    final sections = _state().sections;
    expect(sections.length, 2);
    expect(sections.first.title, 'SERVICES');
    expect(sections.last.title, 'PROTECTED BY WINDOWS');
    expect(
      sections.last.services.every((WindowsService s) => s.isProtected),
      isTrue,
    );
  });

  test('rows are ordered running first, then alphabetically', () {
    final names = _state()
        .visibleServices
        .where((WindowsService s) => !s.isProtected)
        .map((WindowsService s) => s.name)
        .toList();
    expect(names, <String>['braveupdate', 'Spooler']);
  });

  test('a filter that matches nothing produces no sections', () {
    expect(_state(query: 'zzz').sections, isEmpty);
  });
}
