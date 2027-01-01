import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/features/settings/data/settings_prefs_keys.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';

import 'fake_settings_dependencies.dart';

/// The mode is a stored setting like the metric beside it: it survives a
/// relaunch, and a value nobody recognises cannot leave the widget in a state
/// the code has no case for.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a launch that never chose shows the widget above other windows',
      () async {
    final SettingsCubit settings = await openSettings();
    addTearDown(settings.close);

    expect(settings.state.monitoring.widgetLayerMode,
        WidgetLayerMode.alwaysOnTop);
  });

  test('choosing the desktop only mode is written and read back', () async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SettingsCubit settings = await openSettings(prefs: prefs);
    addTearDown(settings.close);

    await settings.setWidgetLayerMode(WidgetLayerMode.desktopOnly);

    expect(
      prefs.getString(SettingsPrefsKeys.widgetLayerMode),
      WidgetLayerMode.desktopOnly.name,
    );
    final SettingsCubit relaunched = await openSettings(prefs: prefs);
    addTearDown(relaunched.close);
    expect(relaunched.state.monitoring.widgetLayerMode,
        WidgetLayerMode.desktopOnly);
  });

  test('a name nobody recognises reads as above other windows', () {
    expect(WidgetLayerMode.fromName('sideways'), WidgetLayerMode.alwaysOnTop);
    expect(WidgetLayerMode.fromName(null), WidgetLayerMode.alwaysOnTop);
    expect(WidgetLayerMode.fromName('desktopOnly'), WidgetLayerMode.desktopOnly);
  });

  test('the exported settings document carries the mode both ways', () async {
    final SettingsCubit settings = await openSettings();
    addTearDown(settings.close);
    await settings.setWidgetLayerMode(WidgetLayerMode.desktopOnly);

    final String document = await settings.exportSettings();
    expect(document, contains('"widgetLayerMode": "desktopOnly"'));

    await settings.setWidgetLayerMode(WidgetLayerMode.alwaysOnTop);
    expect(await settings.importSettings(document), isTrue);
    expect(settings.state.monitoring.widgetLayerMode,
        WidgetLayerMode.desktopOnly);
  });
}
