import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/appx_package_reader.dart';
import 'package:syspulse/core/windows/uninstall_key_reader.dart';
import 'package:syspulse/features/apps_manager/domain/app_classifier.dart';
import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';

UninstallEntry _entry({
  String name = 'Figma',
  String publisher = 'Figma, Inc.',
  String location = r'C:\Program Files\Figma',
  String releaseType = '',
  String parentKeyName = '',
  bool systemComponent = false,
  bool perUser = false,
  int sizeKb = 219136,
  String installDate = '20261209',
  String? productCode,
}) {
  return UninstallEntry(
    hiveName: perUser ? 'HKCU' : 'HKLM',
    subKey: productCode ?? 'Figma',
    hive: 0,
    isPerUser: perUser,
    displayName: name,
    displayVersion: '124.6.2',
    publisher: publisher,
    installLocation: location,
    uninstallString: r'"C:\Program Files\Figma\uninstall.exe" /S',
    quietUninstallString: '',
    installDate: installDate,
    releaseType: releaseType,
    parentKeyName: parentKeyName,
    estimatedSizeKb: sizeKb,
    isSystemComponent: systemComponent,
    isMsi: productCode != null,
    productCode: productCode,
  );
}

AppxPackageEntry _package({
  String name = 'Microsoft.WindowsCalculator',
  bool framework = false,
  String signature = 'Store',
}) {
  return AppxPackageEntry(
    name: name,
    packageFullName: '$name_11.0.0.0_x64__8wekyb3d8bbwe',
    publisher: 'Microsoft Corporation',
    version: '11.0.0.0',
    installLocation: r'C:\Program Files\WindowsApps\\$name',
    isFramework: framework,
    signatureKind: signature,
  );
}

void main() {
  test('a normal machine-wide app is an application that needs elevation', () {
    final InstalledApp app = AppClassifier.fromUninstallEntry(_entry());
    expect(app.kind, AppKind.application);
    expect(app.risk, RemovalRisk.elevated);
    expect(app.sizeLabel, '214 MB');
    expect(app.installedLabel, '09 Dec 2026');
  });

  test('a per-user install needs no elevation', () {
    final InstalledApp app = AppClassifier.fromUninstallEntry(_entry(perUser: true));
    expect(app.risk, RemovalRisk.standard);
  });

  test('patches are updates, never apps', () {
    final InstalledApp app = AppClassifier.fromUninstallEntry(
      _entry(name: 'Security Update for Windows (KB5031234)', releaseType: 'Security Update'),
    );
    expect(app.kind, AppKind.update);
    expect(app.canRemove, isFalse);
  });

  test('Microsoft components under Windows are system components', () {
    final InstalledApp app = AppClassifier.fromUninstallEntry(
      _entry(
        name: 'Microsoft Edge',
        publisher: 'Microsoft Corporation',
        location: r'C:\Windows\SystemApps\Edge',
      ),
    );
    expect(app.kind, AppKind.systemComponent);
    expect(app.risk, RemovalRisk.system);
    expect(app.needsTypedConfirmation, isTrue);
  });

  test('components other apps link against are blocked outright', () {
    for (final String name in <String>[
      'Microsoft Visual C++ 2015-2022 Redistributable (x64)',
      'Microsoft .NET Runtime 8.0.11',
      'Microsoft Edge WebView2 Runtime',
    ]) {
      final InstalledApp app = AppClassifier.fromUninstallEntry(_entry(name: name));
      expect(app.risk, RemovalRisk.blocked, reason: name);
      expect(app.canRemove, isFalse, reason: name);
    }
  });

  test('store packages are store apps, frameworks are blocked', () {
    final InstalledApp app = AppClassifier.fromAppxPackage(_package());
    expect(app.kind, AppKind.storeApp);
    expect(app.displayName, 'Windows Calculator');

    final InstalledApp framework =
        AppClassifier.fromAppxPackage(_package(framework: true));
    expect(framework.canRemove, isFalse);
  });

  test('a Windows-signed package gets the system gate', () {
    final InstalledApp app =
        AppClassifier.fromAppxPackage(_package(name: 'Microsoft.WindowsStore', signature: 'System'));
    expect(app.kind, AppKind.systemComponent);
    expect(app.risk, RemovalRisk.system);
  });

  test('package names are humanised for the row title', () {
    expect(AppClassifier.humanisePackageName('Microsoft.WindowsCalculator'),
        'Windows Calculator');
    expect(AppClassifier.humanisePackageName('Clipchamp.Clipchamp'), 'Clipchamp');
    expect(AppClassifier.humanisePackageName(''), 'Store package');
  });

  test('install dates are parsed only when they are real', () {
    expect(AppClassifier.parseInstallDate('20261209'), DateTime(2026, 12, 9));
    expect(AppClassifier.parseInstallDate(''), isNull);
    expect(AppClassifier.parseInstallDate('2026'), isNull);
    expect(AppClassifier.parseInstallDate('20261309'), isNull);
  });
}
