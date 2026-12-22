import '../entities/service_action_result.dart';
import '../entities/windows_service.dart';

/// Contract the presentation layer depends on. The Win32 implementation lives
/// in `data/`, and tests use a fake.
abstract class ServicesRepository {
  /// Every Win32 service on the machine, drivers excluded.
  Future<List<WindowsService>> listServices();

  Future<ServiceActionResult> start(WindowsService service);

  Future<ServiceActionResult> stop(WindowsService service);

  Future<ServiceActionResult> restart(WindowsService service);

  Future<ServiceActionResult> setStartType(
    WindowsService service,
    ServiceStartType startType, {
    required bool delayed,
  });

  /// True when the current process already holds an elevated token.
  bool isElevated();

  /// Relaunches SysPulse through UAC. Returns true when the prompt was
  /// accepted; the current process exits when it is.
  Future<bool> requestElevation();
}
