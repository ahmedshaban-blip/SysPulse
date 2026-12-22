import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/windows_service_protection_catalog.dart';

void main() {
  test('kernel and security services are protected', () {
    expect(WindowsServiceProtectionCatalog.isProtected('RpcSs'), isTrue);
    expect(WindowsServiceProtectionCatalog.isProtected('windefend'), isTrue);
    expect(WindowsServiceProtectionCatalog.isProtected('TrustedInstaller'), isTrue);
    expect(WindowsServiceProtectionCatalog.isProtected('wuauserv'), isTrue);
  });

  test('ordinary and third-party services are not', () {
    expect(WindowsServiceProtectionCatalog.isProtected('Spooler'), isFalse);
    expect(WindowsServiceProtectionCatalog.isProtected('braveupdate'), isFalse);
    expect(WindowsServiceProtectionCatalog.isProtected('SysMain'), isFalse);
  });

  test('lookup ignores case and surrounding spaces', () {
    expect(WindowsServiceProtectionCatalog.reasonFor('  RPCSs '), isNotNull);
    expect(WindowsServiceProtectionCatalog.reasonFor('rpcsS'), isNotNull);
  });

  test('every protected service carries a reason', () {
    for (final String reason
        in WindowsServiceProtectionCatalog.protectedServices.values) {
      expect(reason.trim(), isNotEmpty);
    }
  });
}
