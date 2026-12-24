/// What happens to one process when a Solo session starts.
enum SoloAction {
  /// The user picked this app, it is allow-listed, or it belongs to one of them.
  keep,

  /// Not picked: suspended, and reversible.
  freeze,

  /// Not picked: ended, and not reversible.
  close,

  /// Windows, Explorer, security or SysPulse itself: never touched.
  skipProtected,
}
