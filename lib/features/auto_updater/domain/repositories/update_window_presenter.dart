/// Brings the window that hosts the update dialog to the front.
///
/// SysPulse can start with the dashboard hidden and only the floating widget
/// on screen; a dialog shown in that state is drawn where nobody can see it.
abstract class UpdateWindowPresenter {
  /// Shows, un-minimises and focuses the main window. Safe to call when the
  /// window is already in front: it then does nothing visible.
  Future<void> reveal();
}
