import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../overlay_widget/presentation/cubit/overlay_cubit.dart';
import 'settings_page.dart';

/// Settings as a surface of the dashboard shell.
///
/// Nothing is pushed, so there is no back button to hunt for: the sidebar and
/// the window's own title bar stay on screen, and Escape puts back the surface
/// the user came from.
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            context.read<OverlayCubit>().closeSettings(),
      },
      child: const Focus(
        autofocus: true,
        child: SettingsPage(),
      ),
    );
  }
}
