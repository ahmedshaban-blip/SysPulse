import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';
import 'package:syspulse/features/apps_manager/domain/uninstall_policy.dart';

InstalledApp _app({
  AppKind kind = AppKind.application,
  RemovalRisk risk = RemovalRisk.standard,
}) {
  return InstalledApp(
    id: 'x',
    displayName: 'Thing',
    publisher: '',
    version: '',
    installLocation: '',
    estimatedBytes: 0,
    kind: kind,
    risk: risk,
    isPerUser: true,
  );
}

void main() {
  test('a normal app may be removed without a restore point', () {
    expect(mayRemove(_app(), restorePointVerified: false), isTrue);
  });

  test('a system component may not, however the caller asks', () {
    final InstalledApp system = _app(
      kind: AppKind.systemComponent,
      risk: RemovalRisk.system,
    );
    expect(mayRemove(system, restorePointVerified: false), isFalse);
    expect(mayRemove(system, restorePointVerified: true), isTrue);
  });

  test('a blocked component never may, verified or not', () {
    final InstalledApp blocked = _app(
      kind: AppKind.systemComponent,
      risk: RemovalRisk.blocked,
    );
    expect(mayRemove(blocked, restorePointVerified: false), isFalse);
    expect(mayRemove(blocked, restorePointVerified: true), isFalse);
  });

  test('a store package follows the normal rule', () {
    final InstalledApp store = _app(kind: AppKind.storeApp);
    expect(mayRemove(store, restorePointVerified: false), isTrue);
  });
}
