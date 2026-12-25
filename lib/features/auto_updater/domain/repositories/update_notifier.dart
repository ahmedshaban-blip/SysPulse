/// The system notification that says a release is waiting.
///
/// Windows is the only platform SysPulse ships on, but the contract stays
/// plain: the host decides when to speak, the notifier decides how.
abstract class UpdateNotifier {
  /// Posts one notification. [onOpen] runs when the user clicks it, and is
  /// where the app comes forward with the dialog.
  Future<void> showUpdateReady({
    required String title,
    required String body,
    required void Function() onOpen,
  });
}
