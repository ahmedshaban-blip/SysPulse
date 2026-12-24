import '../../../services_manager/domain/entities/windows_service.dart';
import '../entities/update_service_record.dart';

/// The five Windows Update services, read and written one call at a time so a
/// refusal can be named instead of swallowed.
abstract class WindowsUpdateServiceControl {
  Future<List<UpdateServiceRecord>> readServices();
  Future<bool> setStartType(String name, ServiceStartType type);
  Future<bool> stop(String name);
  Future<bool> start(String name);
}
