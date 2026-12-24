import '../../../core/windows/protected_system_whitelist.dart';
import '../../../core/windows/win32_process_service.dart';
import '../domain/repositories/notification_process_actions.dart';

/// Closing an app from a notification, through the same taskkill engine the
/// Process Monitor uses, behind the same whitelist.
class Win32NotificationProcessActions implements NotificationProcessActions {
  Win32NotificationProcessActions({required Win32ProcessService processService})
      : _processes = processService;

  final Win32ProcessService _processes;

  @override
  Future<KillResult> kill(String executableName) async {
    if (ProtectedSystemWhitelist.isProtected(executableName)) {
      return const KillResult(
        killed: false,
        refusalReason: 'protected by Windows',
      );
    }
    try {
      await _processes.killProcessTree(
        executableName: executableName,
        pids: const <int>[],
      );
      return const KillResult(killed: true);
    } catch (error) {
      return KillResult(killed: false, refusalReason: '$error');
    }
  }
}
