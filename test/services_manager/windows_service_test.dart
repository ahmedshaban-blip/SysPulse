import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';

WindowsService _service({
  String name = 'Spooler',
  String displayName = 'Print Spooler',
  ServiceRunState runState = ServiceRunState.running,
  ServiceStartType startType = ServiceStartType.automatic,
  bool delayed = false,
  String logonAs = r'LocalSystem',
  String binaryPath = r'C:\Windows\System32\spoolsv.exe',
  String? protectionReason,
}) {
  return WindowsService(
    name: name,
    displayName: displayName,
    runState: runState,
    startType: startType,
    delayedAutoStart: delayed,
    logonAs: logonAs,
    processId: 1928,
    binaryPath: binaryPath,
    isDriver: false,
    protectionReason: protectionReason,
  );
}

void main() {
  test('startup label marks delayed automatic starts', () {
    expect(_service().startupLabel, 'Automatic');
    expect(_service(delayed: true).startupLabel, 'Automatic (Delayed)');
    expect(_service(startType: ServiceStartType.manual).startupLabel, 'Manual');
    expect(_service(startType: ServiceStartType.disabled).startupLabel, 'Disabled');
    expect(_service(startType: ServiceStartType.unknown).startupLabel, 'Unknown');
  });

  test('describeStartup names the type being switched to', () {
    expect(WindowsService.describeStartup(ServiceStartType.automatic, true),
        'Automatic (Delayed)');
    expect(WindowsService.describeStartup(ServiceStartType.manual, true), 'Manual');
  });

  test('state labels cover the pending states', () {
    expect(_service(runState: ServiceRunState.stopPending).stateLabel, 'STOPPING');
    expect(_service(runState: ServiceRunState.stopped).stateLabel, 'STOPPED');
    expect(_service(runState: ServiceRunState.stopPending).isPending, isTrue);
    expect(_service(runState: ServiceRunState.running).isPending, isFalse);
  });

  test('logon account is shortened for the system accounts', () {
    expect(_service(logonAs: r'NT AUTHORITY\NetworkService').logonLabel,
        'Network Service');
    expect(_service(logonAs: r'NT AUTHORITY\LocalService').logonLabel,
        'Local Service');
    expect(_service(logonAs: r'CORP\ahmed').logonLabel, r'CORP\ahmed');
    expect(_service(logonAs: '').logonLabel, 'Unknown');
  });

  test('windows binaries are recognised by their path', () {
    expect(_service().isWindowsBinary, isTrue);
    expect(
      _service(binaryPath: r'C:\Program Files\BraveSoftware\brave.exe')
          .isWindowsBinary,
      isFalse,
    );
  });

  test('protection is carried by the entity, not inferred from the name', () {
    expect(_service().isProtected, isFalse);
    expect(_service(name: 'RpcSs', protectionReason: 'Broker').isProtected, isTrue);
  });
}
