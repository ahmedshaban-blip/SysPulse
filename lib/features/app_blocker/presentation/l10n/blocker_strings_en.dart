import 'blocker_strings.dart';

const BlockerStrings englishBlockerStrings = BlockerStrings(
  engineTitle: "Freeze & Blacklist Engine",
  watchdogTitle: "Watchdog (1.5s)",
  exeHint: "e.g. brave.exe or ChatGPT.exe",
  ifeoLock: "For every account",
  freezeApp: "Freeze App",
  frozenTitle: "FROZEN EXECUTABLES ({n})",
  frozenEmpty:
      "No frozen apps yet. Add an .exe above or click Freeze in Process Monitor.",
  blockedCount: "Blocked {n}x",
  ifeoLocked: "Blocked for every account",
  watchdogActive: "Watchdog Active",
  toggleIfeo: "Block it for every account",
  unblockApp: "Unblock App",
  logsTitle: "RECENT BLOCK LOGS ({n})",
  logsEmpty: "No blocked spawn attempts recorded in this session.",
  logLine: "{time} · {app} — {mechanism}",
  startupTitle: "Startup & Task Guard",
  refreshStartup: "Refresh Startup & Tasks",
  added: "Added \"{app}\" to Freeze & Blacklist Watchdog.",
  unblocked: "Unblocked \"{app}\".",
  ifeoNeedsAdmin:
      "Blocking an app for every account needs full access. Allow SysPulse to make changes and try again.",
  ifeoOn: "{app} is now blocked for every account.",
  ifeoOff: "{app} is no longer blocked for every account.",
  watchdogOn: "Watching for blocked apps in the background.",
  watchdogOff: "Background Watchdog paused.",
  enabled: "Enabled",
  disabled: "Disabled",
  startupToggled: '{state} {name} ({source}).',
  startupGuardNote:
      'Turn off background updaters that keep starting themselves.',
  startupChangeFailed:
      "Windows would not change {name}. It may need full access.",
);
