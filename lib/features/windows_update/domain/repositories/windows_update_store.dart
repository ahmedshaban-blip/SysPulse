import '../entities/windows_update_record.dart';

/// The pause, the disable timestamp and the restore records, on disk.
abstract class WindowsUpdateStore {
  Future<WindowsUpdateRecord> load();
  Future<void> save(WindowsUpdateRecord record);
}
