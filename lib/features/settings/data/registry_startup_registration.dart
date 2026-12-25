import '../../../core/windows/startup_registration_service.dart';
import '../domain/entities/startup_status.dart';
import '../domain/repositories/startup_registration.dart';

/// The real Run entry, wrapped so the settings screen never touches the
/// registry itself and a test can stand in for Windows.
class RegistryStartupRegistration implements StartupRegistration {
  RegistryStartupRegistration({StartupRegistrationService? service})
      : _service = service ?? StartupRegistrationService();

  final StartupRegistrationService _service;

  @override
  Future<bool> isEnabled() => _service.isEnabled();

  @override
  Future<bool> setEnabled(bool enabled) => _service.setEnabled(enabled);

  @override
  Future<StartupStatus> status() => _service.status();

  @override
  String? get lastFailure => _service.lastFailure;
}
