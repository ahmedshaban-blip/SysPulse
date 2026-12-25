import 'dart:io';

import '../../../core/windows/scm_constants.dart';
import '../../../core/windows/scm_service_api.dart';
import '../../../core/windows/scm_service_control.dart';
import '../../../core/windows/win32_privilege_service.dart';
import '../domain/entities/service_action_result.dart';
import '../domain/entities/windows_service.dart';
import '../domain/repositories/services_repository.dart';
import 'service_record_mapper.dart';

/// Win32 implementation of [ServicesRepository].
///
/// It refuses two things on its own: anything that is not a Win32 service on
/// Windows (drivers are never exposed) and any action on a driver record. The
/// protected-service policy is a product decision, so it lives in the cubit
/// where Advanced mode can lift it.
class Win32ServicesRepository implements ServicesRepository {
  Win32ServicesRepository({
    required ScmServiceApi api,
    required ScmServiceControl control,
    required Win32PrivilegeService privilegeService,
  })  : _api = api,
        _control = control,
        _privilegeService = privilegeService;

  final ScmServiceApi _api;
  final ScmServiceControl _control;
  final Win32PrivilegeService _privilegeService;

  @override
  Future<List<WindowsService>> listServices() async {
    if (!Platform.isWindows) return const <WindowsService>[];
    final List<RawServiceRecord> records = _api.enumerate();
    final services = <WindowsService>[];
    for (final RawServiceRecord record in records) {
      final WindowsService service = mapServiceRecord(record);
      if (service.isDriver) continue;
      services.add(service);
    }
    return services;
  }

  @override
  Future<ServiceActionResult> start(WindowsService service) =>
      _run(service, () => _control.start(service.name));

  @override
  Future<ServiceActionResult> stop(WindowsService service) =>
      _run(service, () => _control.stop(service.name));

  @override
  Future<ServiceActionResult> restart(WindowsService service) =>
      _runAsync(service, () => _control.restart(service.name));

  @override
  Future<ServiceActionResult> setStartType(
    WindowsService service,
    ServiceStartType startType, {
    required bool delayed,
  }) {
    final int? code = _startTypeCode(startType);
    if (code == null) {
      return Future<ServiceActionResult>.value(
        const ServiceActionResult(ServiceActionOutcome.unsupported),
      );
    }
    return _run(
      service,
      () => _control.changeStartType(service.name, code, delayed: delayed),
    );
  }

  @override
  bool isElevated() => _privilegeService.isElevated();

  @override
  Future<bool> requestElevation() => _privilegeService.requestAdminElevation();

  Future<ServiceActionResult> _run(
    WindowsService service,
    int Function() action,
  ) async {
    if (!Platform.isWindows || !service.canBeControlled) {
      return const ServiceActionResult(ServiceActionOutcome.unsupported);
    }
    return mapWin32Result(action());
  }

  Future<ServiceActionResult> _runAsync(
    WindowsService service,
    Future<int> Function() action,
  ) async {
    if (!Platform.isWindows || !service.canBeControlled) {
      return const ServiceActionResult(ServiceActionOutcome.unsupported);
    }
    return mapWin32Result(await action());
  }

  int? _startTypeCode(ServiceStartType type) => switch (type) {
        ServiceStartType.automatic => ScmConstants.startAuto,
        ServiceStartType.manual => ScmConstants.startDemand,
        ServiceStartType.disabled => ScmConstants.startDisabled,
        _ => null,
      };
}

/// Maps a Win32 error code onto the outcome the UI reasons about.
ServiceActionResult mapWin32Result(int code) {
  if (code == 0) return const ServiceActionResult.success();
  final ServiceActionOutcome outcome = switch (code) {
    ScmConstants.errorAccessDenied => ServiceActionOutcome.accessDenied,
    ScmConstants.errorServiceDoesNotExist => ServiceActionOutcome.notFound,
    ScmConstants.errorServiceDisabled => ServiceActionOutcome.disabled,
    ScmConstants.errorServiceAlreadyRunning =>
      ServiceActionOutcome.alreadyRunning,
    ScmConstants.errorServiceNotActive => ServiceActionOutcome.notActive,
    ScmConstants.errorDependentServicesRunning =>
      ServiceActionOutcome.dependenciesRunning,
    ScmConstants.errorServiceCannotAcceptCtrl =>
      ServiceActionOutcome.cannotAcceptControl,
    // 1052: the service does not implement this control at all, which is the
    // same answer to the user as refusing it.
    ScmConstants.errorInvalidServiceControl =>
      ServiceActionOutcome.cannotAcceptControl,
    _ => ServiceActionOutcome.failed,
  };
  return ServiceActionResult(outcome, win32Code: code);
}
