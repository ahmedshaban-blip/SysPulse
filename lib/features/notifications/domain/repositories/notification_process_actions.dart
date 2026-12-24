/// What the Kill button on a notification did.
class KillResult {
  const KillResult({required this.killed, this.refusalReason});

  final bool killed;
  final String? refusalReason;
}

/// Closing an app from a notification, behind the same guard as the dashboard.
abstract class NotificationProcessActions {
  Future<KillResult> kill(String executableName);
}
