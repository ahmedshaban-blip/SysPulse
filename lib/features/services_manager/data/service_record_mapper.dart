import '../../../core/windows/scm_constants.dart';
import '../../../core/windows/scm_service_api.dart';
import '../../../core/windows/windows_service_protection_catalog.dart';
import '../domain/entities/windows_service.dart';

/// Turns one SCM record into the entity the UI works with.
WindowsService mapServiceRecord(RawServiceRecord record) {
  return WindowsService(
    name: record.name,
    displayName: record.displayName.isEmpty ? record.name : record.displayName,
    runState: _runState(record.stateCode),
    startType: _startType(record.config.startTypeCode),
    delayedAutoStart: record.config.delayedAutoStart,
    logonAs: record.config.logonAs,
    processId: record.processId,
    binaryPath: record.config.binaryPath,
    isDriver: _isDriver(record.serviceType),
    protectionReason: WindowsServiceProtectionCatalog.reasonFor(record.name),
  );
}

ServiceRunState _runState(int code) => switch (code) {
      ScmConstants.stateRunning => ServiceRunState.running,
      ScmConstants.stateStopped => ServiceRunState.stopped,
      ScmConstants.stateStartPending => ServiceRunState.startPending,
      ScmConstants.stateStopPending => ServiceRunState.stopPending,
      ScmConstants.statePaused => ServiceRunState.paused,
      ScmConstants.statePausePending => ServiceRunState.pausedPending,
      ScmConstants.stateContinuePending => ServiceRunState.continuePending,
      _ => ServiceRunState.unknown,
    };

ServiceStartType _startType(int code) => switch (code) {
      ScmConstants.startBoot => ServiceStartType.boot,
      ScmConstants.startSystem => ServiceStartType.system,
      ScmConstants.startAuto => ServiceStartType.automatic,
      ScmConstants.startDemand => ServiceStartType.manual,
      ScmConstants.startDisabled => ServiceStartType.disabled,
      _ => ServiceStartType.unknown,
    };

bool _isDriver(int serviceType) {
  const int drivers =
      ScmConstants.serviceKernelDriver | ScmConstants.serviceFileSystemDriver;
  return serviceType & drivers != 0;
}
