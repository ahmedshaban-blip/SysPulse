import '../../../services_manager/domain/entities/windows_service.dart';

/// One of the five services, as it was found before anything was changed, so
/// Restore can put it back exactly.
class UpdateServiceRecord {
  const UpdateServiceRecord({
    required this.name,
    required this.startType,
    required this.wasRunning,
    this.originalStart,
  });

  final String name;
  final ServiceStartType startType;
  final bool wasRunning;

  /// The service's own `Start` DWORD when it had to be changed through the
  /// registry because the SCM refused it, so Restore can put it back exactly.
  final int? originalStart;

  @override
  String toString() =>
      '$name ${startType.name} ${wasRunning ? 'running' : 'stopped'}';
}
