import 'dart:io';

import '../../../core/windows/scm_constants.dart';
import '../../../core/windows/scm_service_api.dart';
import '../../../core/windows/scm_service_control.dart';
import '../../services_manager/domain/entities/windows_service.dart';
import '../domain/entities/update_service_record.dart';
import '../domain/repositories/windows_update_service_control.dart';

/// The five services on the real machine, through the SCM code the Services
/// Manager already uses. No second engine, and nothing outside this list is
/// ever touched.
class ScmWindowsUpdateServiceControl implements WindowsUpdateServiceControl {
  ScmWindowsUpdateServiceControl({
    ScmServiceApi api = const ScmServiceApi(),
    ScmServiceControl? control,
  })  : _api = api,
        _control = control ?? ScmServiceControl();

  final ScmServiceApi _api;
  final ScmServiceControl _control;

  static const List<String> managed = <String>[
    'wuauserv',
    'UsoSvc',
    'DoSvc',
    'BITS',
    'WaaSMedicSvc',
  ];

  @override
  Future<List<UpdateServiceRecord>> readServices() async {
    if (!Platform.isWindows) return const <UpdateServiceRecord>[];
    final List<UpdateServiceRecord> found = <UpdateServiceRecord>[];
    for (final RawServiceRecord record in _api.enumerate()) {
      if (!managed.contains(record.name)) continue;
      found.add(
        UpdateServiceRecord(
          name: record.name,
          startType: _startType(record.config.startTypeCode),
          wasRunning: record.stateCode == ScmConstants.stateRunning,
        ),
      );
    }
    return found;
  }

  @override
  Future<bool> setStartType(String name, ServiceStartType type) async {
    if (!Platform.isWindows) return false;
    return _control.changeStartType(name, _code(type), delayed: false) == 0;
  }

  @override
  Future<bool> stop(String name) async {
    if (!Platform.isWindows) return false;
    final int code = _control.stop(name);
    return code == 0 || code == ScmConstants.errorServiceNotActive;
  }

  @override
  Future<bool> start(String name) async {
    if (!Platform.isWindows) return false;
    return _control.start(name) == 0;
  }

  ServiceStartType _startType(int code) => switch (code) {
        ScmConstants.startBoot => ServiceStartType.boot,
        ScmConstants.startSystem => ServiceStartType.system,
        ScmConstants.startAuto => ServiceStartType.automatic,
        ScmConstants.startDemand => ServiceStartType.manual,
        ScmConstants.startDisabled => ServiceStartType.disabled,
        _ => ServiceStartType.unknown,
      };

  int _code(ServiceStartType type) => switch (type) {
        ServiceStartType.boot => ScmConstants.startBoot,
        ServiceStartType.system => ScmConstants.startSystem,
        ServiceStartType.automatic => ScmConstants.startAuto,
        ServiceStartType.manual => ScmConstants.startDemand,
        ServiceStartType.disabled => ScmConstants.startDisabled,
        ServiceStartType.unknown => ScmConstants.startDemand,
      };
}
