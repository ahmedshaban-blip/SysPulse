import 'blocker_strings.dart';

const BlockerStrings englishBlockerStrings = BlockerStrings(
  engineTitle: "Freeze & Blacklist Engine",
  watchdogTitle: "Watchdog (1.5s)",
  exeHint: "e.g. brave.exe or ChatGPT.exe",
  ifeoLock: "IFEO Lock",
  freezeApp: "Freeze App",
  frozenTitle: "FROZEN EXECUTABLES ({n})",
  frozenEmpty:
      "No frozen apps yet. Add an .exe above or click Freeze in Process Monitor.",
  blockedCount: "Blocked {n}x",
  ifeoLocked: "IFEO Kernel Locked",
  watchdogActive: "Watchdog Active",
  toggleIfeo: "Toggle HKLM IFEO Debugger Lock (Admin)",
  unblockApp: "Unblock App",
  logsTitle: "RECENT BLOCK LOGS ({n})",
  logsEmpty: "No blocked spawn attempts recorded in this session.",
  logLine: "{time} · {app} — {mechanism}",
  startupTitle: "Startup & Task Guard",
  refreshStartup: "Refresh Startup & Tasks",
  added: "Added \"{app}\" to Freeze & Blacklist Watchdog.",
  unblocked: "Unblocked \"{app}\".",
  ifeoNeedsAdmin:
      "IFEO Registry Lock requires Administrator privileges. Elevate SysPulse to lock HKLM Image File Execution Options.",
  ifeoOn: "IFEO Kernel Lock enabled for {app}.",
  ifeoOff: "IFEO Kernel Lock removed for {app}.",
  watchdogOn: "Background Watchdog polling active (1.5s interval).",
  watchdogOff: "Background Watchdog paused.",
  enabled: "Enabled",
  disabled: "Disabled",
  startupToggled: '{state} {name} ({source}).',
  startupGuardNote:
      'Disable lingering background updaters in HKCU/HKLM Run and Windows Scheduled Tasks.',
  startupChangeFailed:
      "Could not modify {name}. Administrator rights may be required.",
);
