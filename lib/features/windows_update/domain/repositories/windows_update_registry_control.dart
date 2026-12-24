import '../entities/registry_write_outcome.dart';

/// The service's own `Start` value under
/// `HKLM\SYSTEM\CurrentControlSet\Services\<name>`. `4` means disabled.
///
/// Some of these keys belong to SYSTEM and refuse an administrator write, so
/// [writeStart] reports the Win32 code it got rather than a bare false.
abstract class WindowsUpdateRegistryControl {
  Future<int?> readStart(String serviceName);
  Future<RegistryWriteOutcome> writeStart(String serviceName, int startValue);
}
