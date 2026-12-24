/// An optional second thing a release repository can tell the screen: why the
/// last check failed. The domain contract stays "return null, never throw";
/// this only adds a sentence for the user.
abstract class ReleaseDiagnostics {
  String? get lastFailureReason;
}
