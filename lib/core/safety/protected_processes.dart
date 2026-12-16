/// The hard whitelist. Nothing in here can be killed or frozen from SysPulse,
/// with no override in this build.
///
/// Two rules are deliberately conservative for phase 1:
///  * every name below, plus
///  * anything running out of C:\Windows\.
///
/// That also protects small Windows tools such as notepad. Losing the ability
/// to kill notepad is a cheap price for never being able to kill lsass.
library;

const Set<String> kProtectedNames = <String>{
  'system',
  'registry',
  'memory compression',
  'secure system',
  'smss.exe',
  'csrss.exe',
  'wininit.exe',
  'winlogon.exe',
  'services.exe',
  'lsass.exe',
  'svchost.exe',
  'dwm.exe',
  'fontdrvhost.exe',
  'audiodg.exe',
  'sihost.exe',
  'ctfmon.exe',
  'explorer.exe',
  'spoolsv.exe',
  'msmpeng.exe',
  'nissrv.exe',
  'securityhealthservice.exe',
  'syspulse.exe',
};

/// Human readable reason, used by the UI for the disabled kill button.
String? protectionReason({
  required String name,
  required String exePath,
  required int pid,
  required int selfPid,
}) {
  if (pid == selfPid) return 'this is SysPulse';
  if (kProtectedNames.contains(name.toLowerCase())) return 'protected system process';
  if (exePath.toLowerCase().startsWith(r'c:\windows\')) return r'lives in C:\Windows';
  return null;
}

bool isProtectedProcess({
  required String name,
  required String exePath,
  required int pid,
  required int selfPid,
}) =>
    protectionReason(name: name, exePath: exePath, pid: pid, selfPid: selfPid) != null;
