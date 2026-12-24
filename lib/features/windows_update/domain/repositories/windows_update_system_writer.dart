/// The result of a write attempted as SYSTEM.
class SystemWriteResult {
  const SystemWriteResult(this.ok, {this.detail = ''});

  final bool ok;

  /// Why it failed, in one line, when it did.
  final String detail;
}

/// Writes a service's `Start` value as SYSTEM, which is the account those two
/// protected keys actually belong to. A one-shot scheduled task does the write
/// and is deleted straight after, so nothing is left behind to run later.
abstract class WindowsUpdateSystemWriter {
  Future<SystemWriteResult> writeStart(String serviceName, int startValue);
}
