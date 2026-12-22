import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/features/apps_manager/domain/entities/installed_app.dart';
import 'package:syspulse/features/apps_manager/presentation/cubit/app_section.dart';
import 'package:syspulse/features/apps_manager/presentation/cubit/apps_manager_state.dart';

InstalledApp _app({
  required String name,
  AppKind kind = AppKind.application,
  RemovalRisk risk = RemovalRisk.standard,
  int bytes = 100 * 1024 * 1024,
  String publisher = 'Some Vendor',
}) {
  return InstalledApp(
    id: name,
    displayName: name,
    publisher: publisher,
    version: '1.0',
    installLocation: r'C:\Program Files\$name',
    estimatedBytes: bytes,
    kind: kind,
    risk: risk,
    isPerUser: true,
  );
}

final List<InstalledApp> _apps = <InstalledApp>[
  _app(name: 'Figma'),
  _app(name: 'Brave Browser'),
  _app(name: 'Windows Calculator', kind: AppKind.storeApp),
  _app(
    name: 'Microsoft Edge',
    kind: AppKind.systemComponent,
    risk: RemovalRisk.system,
  ),
  _app(
    name: 'Microsoft .NET Runtime',
    kind: AppKind.systemComponent,
    risk: RemovalRisk.blocked,
  ),
];

AppsManagerState _state({AppsFilter filter = AppsFilter.all, String query = ''}) =>
    AppsManagerState(apps: _apps, filter: filter, searchQuery: query);

void main() {
  test('counts separate apps, store packages and system components', () {
    final AppsManagerState state = _state();
    expect(state.applicationCount, 2);
    expect(state.storeCount, 1);
    expect(state.systemCount, 2);
    expect(state.blockedCount, 1);
  });

  test('total size is summed from the entries that report one', () {
    expect(_state().totalBytes, 500 * 1024 * 1024);
    expect(_state().totalSizeLabel, '500 MB');
  });

  test('filters keep their own kind only', () {
    expect(
      _state(filter: AppsFilter.applications)
          .visibleApps
          .every((InstalledApp a) => a.kind == AppKind.application),
      isTrue,
    );
    expect(_state(filter: AppsFilter.store).visibleApps.single.displayName,
        'Windows Calculator');
    expect(_state(filter: AppsFilter.system).visibleApps.length, 2);
  });

  test('search covers name, publisher and install path', () {
    expect(_state(query: 'brave').visibleApps.single.displayName, 'Brave Browser');
    expect(_state(query: 'some vendor').visibleApps.length, 5);
    expect(_state(query: 'windows calculator').visibleApps.length, 1);
    expect(_state(query: 'zzz').visibleApps, isEmpty);
  });

  test('system components sit in their own section, after the apps', () {
    final List<AppSection> sections = _state().sections;
    expect(sections.length, 2);
    expect(sections.first.title, 'APPLICATIONS');
    expect(sections.last.title, 'SYSTEM COMPONENTS');
    expect(sections.last.isSystem, isTrue);
  });

  test('a blocked component still appears, so it can be seen and explained', () {
    final List<InstalledApp> visible = _state().visibleApps;
    expect(
      visible.any((InstalledApp a) => a.displayName == 'Microsoft .NET Runtime'),
      isTrue,
    );
  });
}
