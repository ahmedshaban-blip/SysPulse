/// Hardcoded Protected System Whitelist.
///
/// Prevents SysPulse from ever terminating, freezing, or applying IFEO
/// debugger locks to critical Windows kernel, session, security, or shell
/// processes.
class ProtectedSystemWhitelist {
  const ProtectedSystemWhitelist._();

  static const Set<String> _protectedExecutables = <String>{
    'system',
    'registry',
    'idle',
    'memory compression',
    'smss.exe',
    'csrss.exe',
    'wininit.exe',
    'services.exe',
    'lsass.exe',
    'lsm.exe',
    'svchost.exe',
    'winlogon.exe',
    'dwm.exe',
    'explorer.exe',
    'sihost.exe',
    'fontdrvhost.exe',
    'taskhostw.exe',
    'runtimebroker.exe',
    'searchhost.exe',
    'startmenuexperiencehost.exe',
    'shellexperiencehost.exe',
    'ctfmon.exe',
    'audiodg.exe',
    'spoolsv.exe',
    'msmpeng.exe',
    'nissrv.exe',
    'securityhealthservice.exe',
    'securityhealthsystray.exe',
    'wlanext.exe',
    'conhost.exe',
    'dllhost.exe',
    'wmiprvse.exe',
    'syspulse.exe',
  };

  static String normalize(String executableName) {
    final trimmed = executableName.trim().toLowerCase();
    final slashIndex = trimmed.lastIndexOf(RegExp(r'[/\\]'));
    return slashIndex >= 0 ? trimmed.substring(slashIndex + 1) : trimmed;
  }

  static bool isProtected(String executableName, {int? pid}) {
    if (pid != null && (pid == 0 || pid == 4)) {
      return true;
    }
    final normalized = normalize(executableName);
    if (normalized.isEmpty) return true;
    if (_protectedExecutables.contains(normalized)) return true;
    if (!normalized.endsWith('.exe') &&
        _protectedExecutables.contains('$normalized.exe')) {
      return true;
    }
    return false;
  }

  static void assertNotProtected(String executableName, {int? pid}) {
    if (isProtected(executableName, pid: pid)) {
      throw ProtectedProcessException(executableName);
    }
  }
}

class ProtectedProcessException implements Exception {
  ProtectedProcessException(this.executableName);

  final String executableName;

  @override
  String toString() =>
      'Safety Guardrail: "$executableName" is a protected Windows system process and cannot be killed or blocked.';
}
