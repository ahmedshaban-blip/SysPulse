import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/solo_protection_catalog.dart';

import 'fake_solo_dependencies.dart';

/// Whatever the user picks, these are never frozen and never closed. Getting
/// this wrong closes Explorer or the antivirus, so it is tested by name.
void main() {
  SoloProcess at(String executableName, {int pid = 100}) =>
      soloProcess(pid, executableName);

  test('Explorer and the Windows session processes are protected', () {
    for (final String name in <String>[
      'explorer.exe',
      'lsass.exe',
      'svchost.exe',
      'services.exe',
      'winlogon.exe',
      'System',
    ]) {
      expect(SoloProtectionCatalog.isProtected(at(name)), isTrue,
          reason: name);
    }
  });

  test('security products are protected and say why', () {
    for (final String name in <String>[
      'MsMpEng.exe',
      'NisSrv.exe',
      'SecurityHealthSystray.exe',
    ]) {
      final SoloProcess process = at(name);
      expect(SoloProtectionCatalog.isProtected(process), isTrue, reason: name);
      expect(
        SoloProtectionCatalog.reasonFor(process)!.toLowerCase(),
        contains('security'),
        reason: name,
      );
    }
  });

  test('SysPulse never freezes or closes itself', () {
    final SoloProcess self = at('SysPulse.exe');

    expect(SoloProtectionCatalog.isProtected(self), isTrue);
    expect(SoloProtectionCatalog.reasonFor(self), contains('SysPulse'));
  });

  test('ordinary apps are not protected', () {
    for (final String name in <String>[
      'brave.exe',
      'discord.exe',
      'steam.exe',
      'Code.exe',
    ]) {
      expect(SoloProtectionCatalog.isProtected(at(name)), isFalse,
          reason: name);
      expect(SoloProtectionCatalog.reasonFor(at(name)), isNull, reason: name);
    }
  });

  test('the check ignores case, because Windows does', () {
    expect(SoloProtectionCatalog.isProtected(at('LSASS.EXE')), isTrue);
    expect(SoloProtectionCatalog.isProtected(at('MsMpEng.EXE')), isTrue);
    expect(SoloProtectionCatalog.isProtected(at('BRAVE.EXE')), isFalse);
  });

  test('a process with no name is left alone rather than guessed at', () {
    expect(SoloProtectionCatalog.isProtected(at('')), isFalse);
  });
}
