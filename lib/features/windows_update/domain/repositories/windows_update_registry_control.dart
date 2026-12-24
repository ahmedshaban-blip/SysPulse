/// The service's own `Start` value under
/// `HKLM\SYSTEM\CurrentControlSet\Services\<name>`, which Windows lets an
/// elevated process write even when the service control manager refuses the
/// change. `4` means disabled.
abstract class WindowsUpdateRegistryControl {
  Future<int?> readStart(String serviceName);
  Future<bool> writeStart(String serviceName, int startValue);
}
