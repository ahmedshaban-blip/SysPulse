import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import '../../../overlay_widget/presentation/cubit/overlay_state.dart' as overlay;
import '../../../settings/domain/entities/widget_layer_mode.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import 'title_bar_action_button.dart';
import 'widget_mode_chooser.dart';

/// The title bar's floating-widget button.
///
/// Hidden: every click opens the two-mode chooser, and picking one saves it and
/// shows the widget in that mode straight away. Showing: the same click hides
/// the widget, as it always has.
class WidgetModeButton extends StatefulWidget {
  const WidgetModeButton({super.key});

  @override
  State<WidgetModeButton> createState() => _WidgetModeButtonState();
}

class _WidgetModeButtonState extends State<WidgetModeButton> {
  /// Owned here so a pick can close the menu it was made in.
  final MenuController _menu = MenuController();

  /// Saves the pick first, then shows the widget: the mode reaches the native
  /// side before the show message does, so the widget appears where it was
  /// asked to.
  Future<void> _pick(WidgetLayerMode mode) async {
    _menu.close();
    final SettingsCubit settings = context.read<SettingsCubit>();
    final OverlayCubit overlay = context.read<OverlayCubit>();
    await settings.setWidgetLayerMode(mode);
    await overlay.showFloatingWidget();
  }

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;

    return BlocBuilder<OverlayCubit, overlay.OverlayState>(
      builder: (BuildContext context, overlay.OverlayState state) {
        final bool showing = state.isFloatingWidgetOpen;
        final WidgetLayerMode mode =
            context.watch<SettingsCubit>().state.monitoring.widgetLayerMode;

        return MenuAnchor(
          controller: _menu,
          style: MenuStyle(
            backgroundColor:
                WidgetStatePropertyAll<Color>(tokens.surfaceElevated),
            surfaceTintColor:
                const WidgetStatePropertyAll<Color>(Colors.transparent),
            padding: const WidgetStatePropertyAll<EdgeInsets>(EdgeInsets.zero),
            elevation: const WidgetStatePropertyAll<double>(14),
            shape: WidgetStatePropertyAll<OutlinedBorder?>(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: tokens.borderSubtle),
              ),
            ),
          ),
          menuChildren: <Widget>[
            WidgetModeChooser(
              mode: mode,
              strings: context.appStrings,
              onPicked: _pick,
            ),
          ],
          builder: (
            BuildContext context,
            MenuController controller,
            Widget? child,
          ) {
            return TitleBarActionButton(
              tooltip: showing
                  ? context.appStrings.hideWidget
                  : context.appStrings.showWidget,
              icon: showing
                  ? Icons.picture_in_picture_alt
                  : Icons.picture_in_picture_alt_outlined,
              isActive: showing,
              onTap: () {
                if (showing) {
                  context.read<OverlayCubit>().toggleFloatingWidget();
                  return;
                }
                if (controller.isOpen) {
                  controller.close();
                } else {
                  controller.open();
                }
              },
            );
          },
        );
      },
    );
  }
}
