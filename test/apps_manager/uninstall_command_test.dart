import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/apps_manager/data/uninstall_command.dart';
import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';

InstalledApp _app({
  String? productCode,
  String? uninstall,
  String? quietUninstall,
  String? packageFullName,
  AppKind kind = AppKind.application,
}) {
  return InstalledApp(
    id: 'x',
    displayName: 'Figma',
    publisher: 'Figma, Inc.',
    version: '1.0',
    installLocation: '',
    estimatedBytes: 0,
    kind: kind,
    risk: RemovalRisk.standard,
    isPerUser: true,
    productCode: productCode,
    uninstallCommand: uninstall,
    quietUninstallCommand: quietUninstall,
    packageFullName: packageFullName,
  );
}

void main() {
  test('an MSI product uses msiexec with the product code', () {
    final UninstallCommand? command = buildUninstallCommand(
      _app(productCode: '{6F3A9C21-4E7B-4C1D-9E2A-8B5D0F1A7C34}'),
      quiet: true,
      allUsers: false,
    );
    expect(command!.executable, 'msiexec.exe');
    expect(command.arguments, contains('/x'));
    expect(command.arguments, contains('{6F3A9C21-4E7B-4C1D-9E2A-8B5D0F1A7C34}'));
    expect(command.arguments, contains('/qn'));
  });

  test('the quiet uninstaller is preferred when it exists', () {
    final UninstallCommand? command = buildUninstallCommand(
      _app(
        uninstall: r'"C:\Program Files\Figma\uninstall.exe"',
        quietUninstall: r'"C:\Program Files\Figma\uninstall.exe" /S',
      ),
      quiet: true,
      allUsers: false,
    );
    expect(command!.executable, r'C:\Program Files\Figma\uninstall.exe');
    expect(command.arguments, <String>['/S']);
  });

  test('quoted paths survive the split', () {
    final UninstallCommand? command = parseCommandLine(
      r'"C:\Program Files\My App\uninst.exe" /remove /silent',
    );
    expect(command!.executable, r'C:\Program Files\My App\uninst.exe');
    expect(command.arguments, <String>['/remove', '/silent']);
  });

  test('store packages go through the Appx cmdlet, per account or all users', () {
    final InstalledApp app = _app(
      kind: AppKind.storeApp,
      packageFullName: 'Figma.Desktop_1.0.0.0_x64__abc',
    );
    final UninstallCommand one =
        buildUninstallCommand(app, quiet: true, allUsers: false)!;
    expect(one.executable, 'powershell');
    expect(one.display, contains('Remove-AppxPackage -Package'));
    expect(one.display, isNot(contains('-AllUsers')));

    final UninstallCommand all =
        buildUninstallCommand(app, quiet: true, allUsers: true)!;
    expect(all.display, contains('-AllUsers'));
  });

  test('nothing to run when the entry has no uninstaller', () {
    expect(
      buildUninstallCommand(_app(), quiet: true, allUsers: false),
      isNull,
    );
  });
}
