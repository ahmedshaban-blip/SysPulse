import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/scm_constants.dart';
import 'package:syspulse/core/windows/scm_service_api.dart';
import 'package:syspulse/core/windows/scm_service_config.dart';
import 'package:syspulse/features/services_manager/data/service_record_mapper.dart';
import 'package:syspulse/features/services_manager/data/win32_services_repository.dart';
import 'package:syspulse/features/services_manager/domain/entities/service_action_result.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';

RawServiceRecord _record({
  String name = 'Spooler',
  String displayName = 'Print Spooler',
  int state = ScmConstants.stateRunning,
  int startType = ScmConstants.startAuto,
  bool delayed = false,
  int serviceType = ScmConstants.serviceWin32OwnProcess,
  bool readable = true,
}) {
  return RawServiceRecord(
    name: name,
    displayName: displayName,
    stateCode: state,
    serviceType: serviceType,
    processId: 42,
    config: RawServiceConfig(
      startTypeCode: readable ? startType : -1,
      logonAs: r'LocalSystem',
      binaryPath: r'C:\Windows\System32\spoolsv.exe',
      delayedAutoStart: delayed,
      readable: readable,
    ),
  );
}

void main() {
  test('maps state and start type codes onto the entity', () {
    final WindowsService service = mapServiceRecord(_record());
    expect(service.runState, ServiceRunState.running);
    expect(service.startType, ServiceStartType.automatic);
    expect(service.processId, 42);
  });

  test('an unreadable config keeps the row but marks the start type unknown', () {
    final WindowsService service = mapServiceRecord(_record(readable: false));
    expect(service.startType, ServiceStartType.unknown);
    expect(service.isRunning, isTrue);
  });

  test('missing display name falls back to the internal name', () {
    expect(mapServiceRecord(_record(displayName: '')).displayName, 'Spooler');
  });

  test('driver service types are flagged', () {
    final WindowsService service =
        mapServiceRecord(_record(serviceType: ScmConstants.serviceKernelDriver));
    expect(service.isDriver, isTrue);
  });

  test('protected names are stamped from the catalog', () {
    final WindowsService service = mapServiceRecord(_record(name: 'RpcSs'));
    expect(service.isProtected, isTrue);
    expect(service.protectionReason, isNotNull);
  });

  test('win32 error codes map onto outcomes', () {
    expect(mapWin32Result(0).isSuccess, isTrue);
    expect(mapWin32Result(ScmConstants.errorAccessDenied).outcome,
        ServiceActionOutcome.accessDenied);
    expect(mapWin32Result(ScmConstants.errorServiceDisabled).outcome,
        ServiceActionOutcome.disabled);
    expect(mapWin32Result(ScmConstants.errorDependentServicesRunning).outcome,
        ServiceActionOutcome.dependenciesRunning);
    expect(mapWin32Result(9999).outcome, ServiceActionOutcome.failed);
  });
}
