/// Which level is in effect right now. Disabled services are the stronger
/// state: a pause can be set underneath it without changing what Windows does.
enum WindowsUpdateLevel {
  active,
  paused,
  servicesDisabled,

  /// Some of the five changed and some did not. The card must say which.
  servicesPartiallyDisabled,
}
