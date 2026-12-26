import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/protected_system_whitelist.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_process.dart';
import 'package:syspulse/features/solo_mode/domain/solo_protection_catalog.dart';

/// The freeze engine asserts against [ProtectedSystemWhitelist] before it
/// touches a process. Solo Mode chooses its targets from [SoloProtectionCatalog].
/// When those two lists disagree, Solo Mode picks a target the engine refuses,
/// the refusal comes back as an exception, and Start dies with nothing frozen.
/// These tests are the guard against that disagreement coming back.
void main() {
  const List<String> whitelistOnlyNames = <String>[
    'Memory Compression',
    'Idle',
    'wlanext.exe',
  ];

  test('everything the freeze engine refuses is also protected in Solo Mode',
      () {
    for (final String name in whitelistOnlyNames) {
      expect(
        ProtectedSystemWhitelist.isProtected(name),
        isTrue,
        reason: '$name is refused by the engine',
      );
      expect(
        SoloProtectionCatalog.isProtected(
          SoloProcess(pid: 500, executableName: name),
        ),
        isTrue,
        reason: '$name must never be chosen as a Solo Mode target',
      );
    }
  });

  test('a whitelisted name is never a freeze target', () {
    for (final String name in whitelistOnlyNames) {
      expect(
        SoloProtectionCatalog.reasonFor(
          SoloProcess(pid: 500, executableName: name),
        ),
        isNotNull,
      );
    }
  });

  test('pid 0 and pid 4 are protected by the engine and by Solo Mode', () {
    expect(ProtectedSystemWhitelist.isProtected('anything.exe', pid: 0), isTrue);
    expect(ProtectedSystemWhitelist.isProtected('anything.exe', pid: 4), isTrue);
    expect(
      SoloProtectionCatalog.isProtected(
        SoloProcess(pid: 0, executableName: 'System Idle Process'),
      ),
      isTrue,
    );
  });

  test('an ordinary app is still free to be frozen', () {
    expect(
      SoloProtectionCatalog.isProtected(
        SoloProcess(pid: 4242, executableName: 'chrome.exe'),
      ),
      isFalse,
    );
    expect(
      SoloProtectionCatalog.isProtected(
        SoloProcess(pid: 4243, executableName: 'ApplicationFrameHost.exe'),
      ),
      isFalse,
    );
  });
}
