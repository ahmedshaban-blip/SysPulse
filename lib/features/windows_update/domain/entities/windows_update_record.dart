import 'update_service_record.dart';

/// Everything the app has to remember to be able to undo itself: the pause it
/// set, when it disabled the services, and how each one looked beforehand.
class WindowsUpdateRecord {
  const WindowsUpdateRecord({
    this.pausedUntil,
    this.disabledSince,
    this.originals = const <String, UpdateServiceRecord>{},
  });

  final DateTime? pausedUntil;
  final DateTime? disabledSince;
  final Map<String, UpdateServiceRecord> originals;

  bool get hasAnything =>
      pausedUntil != null || disabledSince != null || originals.isNotEmpty;
}
