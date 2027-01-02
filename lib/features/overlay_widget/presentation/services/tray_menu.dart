import 'package:tray_manager/tray_manager.dart';

import '../../../../core/l10n/app_strings.dart';
import '../../../settings/domain/entities/widget_layer_mode.dart';

/// The tray's right-click menu, built as data so the two-mode submenu can be
/// checked without a Windows notification area.
///
/// The two modes are checkbox items: the ticked one is the stored value, the
/// same value the title bar and the Settings screen use.
Menu buildTrayMenu({
  required AppStrings strings,
  required WidgetLayerMode mode,
}) {
  return Menu(
    items: <MenuItem>[
      MenuItem(key: 'open_dashboard', label: strings.trayOpen),
      MenuItem(key: 'quick_popup', label: strings.trayQuick),
      MenuItem(key: 'toggle_focus', label: strings.trayFocus),
      MenuItem(key: 'purge_ram', label: strings.trayPurge),
      MenuItem(key: 'toggle_overlay', label: strings.trayWidget),
      MenuItem.submenu(
        key: 'widget_layer',
        label: strings.widgetLayer,
        submenu: Menu(
          items: <MenuItem>[
            MenuItem.checkbox(
              key: 'widget_layer_top',
              label: strings.layerAlwaysOnTop,
              checked: mode == WidgetLayerMode.alwaysOnTop,
            ),
            MenuItem.checkbox(
              key: 'widget_layer_desktop',
              label: strings.layerDesktopOnly,
              checked: mode == WidgetLayerMode.desktopOnly,
            ),
          ],
        ),
      ),
      MenuItem.separator(),
      MenuItem(key: 'exit_app', label: strings.trayExit),
    ],
  );
}
