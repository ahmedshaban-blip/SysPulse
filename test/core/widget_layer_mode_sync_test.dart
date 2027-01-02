import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/app/widget_metric_sync.dart';
import 'package:syspulse/core/windows/overlay_surface_port.dart';
import 'package:syspulse/features/settings/domain/entities/network_metric_mode.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';
import 'package:syspulse/features/settings/domain/entities/widget_metric.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import '../settings/fake_settings_dependencies.dart';

/// What matters is not the field in the state but the mode that reaches the
/// overlay, at startup and live, in both directions.
class _FakeOverlay implements OverlaySurfacePort {
  final List<WidgetLayerMode> layers = <WidgetLayerMode>[];
  final List<NetworkMetricMode> networks = <NetworkMetricMode>[];
  final List<String> visibility = <String>[];

  @override
  void showWidgetMetric(WidgetMetric metric) {}

  @override
  void showWidgetLayerMode(WidgetLayerMode mode) => layers.add(mode);

  @override
  void showNetworkMetricMode(NetworkMetricMode mode) => networks.add(mode);

  @override
  void showNetworkSpeedVisibility({
    required bool compact,
    required bool expanded,
  }) =>
      visibility.add('\$compact/\$expanded');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a launch that never chose starts above every window', () async {
    final SettingsCubit settings = await openSettings();
    addTearDown(settings.close);
    final _FakeOverlay overlay = _FakeOverlay();
    final WidgetMetricSync sync =
        WidgetMetricSync(settings: settings, port: overlay);
    addTearDown(sync.dispose);

    sync.start();

    expect(overlay.layers, <WidgetLayerMode>[WidgetLayerMode.alwaysOnTop]);
  });

  test('changing the mode reaches the overlay without a relaunch', () async {
    final SettingsCubit settings = await openSettings();
    addTearDown(settings.close);
    final _FakeOverlay overlay = _FakeOverlay();
    final WidgetMetricSync sync =
        WidgetMetricSync(settings: settings, port: overlay);
    addTearDown(sync.dispose);
    sync.start();

    await settings.setWidgetLayerMode(WidgetLayerMode.desktopOnly);
    await Future<void>.delayed(Duration.zero);

    expect(overlay.layers, <WidgetLayerMode>[
      WidgetLayerMode.alwaysOnTop,
      WidgetLayerMode.desktopOnly,
    ]);
  });

  test('a saved mode is what the next launch pushes', () async {
    final SettingsCubit first = await openSettings();
    addTearDown(first.close);
    await first.setWidgetLayerMode(WidgetLayerMode.desktopOnly);

    final SettingsCubit second = await openSettings();
    addTearDown(second.close);
    final _FakeOverlay overlay = _FakeOverlay();
    final WidgetMetricSync sync =
        WidgetMetricSync(settings: second, port: overlay);
    addTearDown(sync.dispose);

    sync.start();

    expect(overlay.layers.single, WidgetLayerMode.desktopOnly);
  });
}
