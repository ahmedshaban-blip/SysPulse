import 'package:flutter_test/flutter_test.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:syspulse/core/l10n/app_strings.dart';
import 'package:syspulse/features/overlay_widget/presentation/services/tray_menu.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';
import 'package:syspulse/features/settings/presentation/l10n/settings_strings.dart';

/// The tray's submenu is the third way to set the widget's place. It has to
/// carry the same two words the settings screen does, and its tick has to be
/// the stored value rather than anything it remembers.
void main() {
  MenuItem submenu(Menu menu) => menu.items!.firstWhere(
        (MenuItem item) => item.key == 'widget_layer',
      );

  test('the menu keeps everything it had and adds the two places', () {
    final Menu menu = buildTrayMenu(
      strings: AppStrings.of(AppLanguage.english),
      mode: WidgetLayerMode.alwaysOnTop,
    );
    final List<String?> keys =
        menu.items!.map((MenuItem item) => item.key).toList();

    expect(keys, containsAll(<String>[
      'open_dashboard',
      'quick_popup',
      'toggle_focus',
      'purge_ram',
      'toggle_overlay',
      'widget_layer',
      'exit_app',
    ]));
    final MenuItem layer = submenu(menu);
    expect(layer.submenu, isNotNull);
    expect(
      layer.submenu!.items!.map((MenuItem item) => item.key),
      <String>['widget_layer_top', 'widget_layer_desktop'],
    );
  });

  test('the ticked place is the stored one, both ways', () {
    for (final WidgetLayerMode mode in WidgetLayerMode.values) {
      final MenuItem layer = submenu(buildTrayMenu(
        strings: AppStrings.of(AppLanguage.english),
        mode: mode,
      ));
      final List<MenuItem> choices = layer.submenu!.items!;

      expect(choices[0].checked, mode == WidgetLayerMode.alwaysOnTop);
      expect(choices[1].checked, mode == WidgetLayerMode.desktopOnly);
    }
  });

  test('the submenu uses the same words as the settings screen', () {
    for (final AppLanguage language in AppLanguage.values) {
      final SettingsStrings settings = SettingsStrings.of(language);
      final MenuItem layer = submenu(buildTrayMenu(
        strings: AppStrings.of(language),
        mode: WidgetLayerMode.alwaysOnTop,
      ));
      final List<MenuItem> choices = layer.submenu!.items!;

      expect(layer.label, settings.widgetLayer);
      expect(choices[0].label, settings.layerAlwaysOnTop);
      expect(choices[1].label, settings.layerDesktopOnly);
    }
  });
}
