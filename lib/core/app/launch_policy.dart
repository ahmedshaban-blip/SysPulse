/// What a second copy of SysPulse should do when one is already running.
enum SecondLaunchDecision {
  /// Start normally: the user turned the single-instance setting off.
  proceed,

  /// Bring the running window forward and leave this process.
  handOffToRunningInstance,
}

SecondLaunchDecision decideSecondLaunch({
  required bool alreadyRunning,
  required bool singleInstanceEnabled,
}) {
  if (alreadyRunning && singleInstanceEnabled) {
    return SecondLaunchDecision.handOffToRunningInstance;
  }
  return SecondLaunchDecision.proceed;
}

/// Whether a launch shows the widget with the dashboard closed.
///
/// Starting with Windows and the "start minimized" setting together decide it;
/// a normal launch always shows the dashboard, because the user just asked for
/// it by double-clicking the icon.
bool shouldStartMinimized({
  required bool launchedFromStartup,
  required bool startMinimizedSetting,
}) =>
    launchedFromStartup && startMinimizedSetting;
