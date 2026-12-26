import '../../../core/windows/protected_system_whitelist.dart';
import 'entities/solo_process.dart';

/// The processes Solo Mode never freezes and never closes, whatever the user
/// selects. Getting this wrong closes Explorer or the antivirus.
class SoloProtectionCatalog {
  const SoloProtectionCatalog._();

  /// Windows session and shell processes, plus SysPulse itself.
  static const Set<String> _systemNames = <String>{
    'system',
    'system idle process',
    'registry',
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
    'conhost.exe',
    'dllhost.exe',
    'wmiprvse.exe',
    'syspulse.exe',
  };

  /// The parts of Windows that take the user's input, draw the shell and host
  /// app frames. Suspending one of these is felt immediately as a lagging
  /// pointer, a keyboard that answers late, or windows that stop repainting -
  /// they are infrastructure, not apps the user can put away.
  static const Set<String> _interfaceNames = <String>{
    'textinputhost.exe',
    'applicationframehost.exe',
    'searchapp.exe',
    'searchhost.exe',
    'widgets.exe',
    'widgetservice.exe',
    'lockapp.exe',
    'shellhost.exe',
    'backgroundtaskhost.exe',
    'startmenuexperiencehost.exe',
  };

  /// Antivirus and the Windows security stack.
  static const Set<String> _securityNames = <String>{
    'msmpeng.exe',
    'nissrv.exe',
    'securityhealthservice.exe',
    'securityhealthsystray.exe',
    'mpdefendercoreservice.exe',
    'windefend.exe',
  };

  static String normalize(String executableName) {
    final String trimmed = executableName.trim().toLowerCase();
    final int slash = trimmed.lastIndexOf(RegExp(r'[/\\]'));
    final String base = slash >= 0 ? trimmed.substring(slash + 1) : trimmed;
    if (base.isEmpty) return '';
    return base.endsWith('.exe') ? base : '$base.exe';
  }

  static bool isProtected(SoloProcess process) => reasonFor(process) != null;

  /// Why it is protected, or null when it is not.
  ///
  /// The freeze engine asserts against [ProtectedSystemWhitelist] before it
  /// touches a process, so that list is consulted here too: a name it protects
  /// can never be chosen as a target, whatever this catalog happens to say.
  /// Its own list is checked on the raw image name, because the whitelist also
  /// carries names without an extension ("Memory Compression", "Idle").
  static String? reasonFor(SoloProcess process) {
    final String name = normalize(process.executableName);
    if (name.isEmpty) return null;
    final String bare =
        name.endsWith('.exe') ? name.substring(0, name.length - 4) : name;
    if (_securityNames.contains(name) || _securityNames.contains(bare)) {
      return '$name is a security product. Solo Mode never touches it.';
    }
    if (_interfaceNames.contains(name) || _interfaceNames.contains(bare)) {
      return '$name is part of the Windows interface. Solo Mode never touches '
          'it.';
    }
    if (bare == 'syspulse') {
      return 'SysPulse never freezes or closes itself.';
    }
    if (ProtectedSystemWhitelist.isProtected(process.executableName,
        pid: process.pid)) {
      return '$name is a Windows system process. Solo Mode never touches it.';
    }
    if (_systemNames.contains(name) || _systemNames.contains(bare)) {
      return '$name is a Windows system process. Solo Mode never touches it.';
    }
    return null;
  }
}
