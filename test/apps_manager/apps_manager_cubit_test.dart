import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';
import 'package:syspulse/features/apps_manager/domain/entities/leftover_item.dart';
import 'package:syspulse/features/apps_manager/domain/entities/uninstall_result.dart';
import 'package:syspulse/features/apps_manager/presentation/cubit/apps_manager_cubit.dart';
import 'package:syspulse/features/apps_manager/presentation/cubit/apps_manager_state.dart';

import 'fake_apps_repository.dart';

void main() {
  late FakeAppsRepository repository;
  late AppsManagerCubit cubit;

  setUp(() {
    repository = FakeAppsRepository(<InstalledApp>[
      _app(),
      _app(name: 'Microsoft Edge', kind: AppKind.systemComponent, risk: RemovalRisk.system),
      _app(name: 'Security Update for Windows', kind: AppKind.update, risk: RemovalRisk.blocked),
    ]);
    cubit = AppsManagerCubit(repository: repository);
  });

  tearDown(() async {
    await cubit.close();
  });

  test('load keeps apps and system components, drops updates', () async {
    await cubit.load();
    expect(cubit.state.apps.length, 2);
    expect(
      cubit.state.apps.any((InstalledApp a) => a.kind == AppKind.update),
      isFalse,
    );
    expect(cubit.state.isElevated, isTrue);
  });

  test('a normal uninstall reports success and refreshes', () async {
    await cubit.load();
    final UninstallResult? result =
        await cubit.uninstall(cubit.state.apps.first, allUsers: false);

    expect(result!.isSuccess, isTrue);
    expect(cubit.state.statusMessage, contains('Removed "Figma"'));
    expect(cubit.state.apps.length, 1);
  });

  test('a blocked component is refused before anything runs', () async {
    await cubit.load();
    final InstalledApp blocked = _app(
      name: 'Microsoft .NET Runtime',
      kind: AppKind.systemComponent,
      risk: RemovalRisk.blocked,
    );

    final UninstallResult? result = await cubit.uninstall(blocked, allUsers: false);

    expect(result, isNull);
    expect(repository.calls, isEmpty);
    expect(cubit.state.errorMessage, contains('protected'));
  });

  test('the restore point runs first and aborts when it fails', () async {
    repository.restorePointWorks = false;
    await cubit.load();

    final UninstallResult? result = await cubit.uninstall(
      cubit.state.apps.first,
      allUsers: false,
      createRestorePoint: true,
    );

    expect(result, isNull);
    expect(repository.calls.single, startsWith('restore:'));
    expect(cubit.state.errorMessage, contains('restore point'));
    expect(cubit.state.isActing, isFalse);
  });

  test('a failing uninstaller says which code came back', () async {
    repository.result = const UninstallResult(UninstallOutcome.failed, exitCode: 1603);
    await cubit.load();

    await cubit.uninstall(cubit.state.apps.first, allUsers: false);

    expect(cubit.state.errorMessage, contains('1603'));
    expect(cubit.state.statusMessage, isNull);
  });

  test('leftover deletion reports how many items went', () async {
    await cubit.load();
    final List<LeftoverItem> items = <LeftoverItem>[
      const LeftoverItem(path: r'C:\Program Files\Figma', kind: LeftoverKind.folder, label: 'Install folder'),
    ];

    await cubit.deleteLeftovers(items, app: _app());

    expect(cubit.state.statusMessage, contains('Deleted 1 leftover item'));
  });
}
