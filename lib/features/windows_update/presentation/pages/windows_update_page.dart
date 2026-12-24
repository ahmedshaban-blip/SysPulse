import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/windows_update_strings.dart';
import '../cubit/windows_update_cubit.dart';
import '../cubit/windows_update_state.dart';
import '../widgets/windows_update_actions.dart';
import '../widgets/windows_update_status_card.dart';

/// Windows Update: two levels and one undo, with what each level does spelled
/// out before the user presses anything.
class WindowsUpdatePage extends StatelessWidget {
  const WindowsUpdatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final WindowsUpdateStrings strings =
        WindowsUpdateStrings.of(languageOf(context));
    return BlocBuilder<WindowsUpdateCubit, WindowsUpdateState>(
      builder: (BuildContext context, WindowsUpdateState state) {
        return Material(
          color: tokens.background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                WindowsUpdateStatusCard(state: state),
                const SizedBox(height: 14),
                WindowsUpdateActions(state: state),
              ],
            ),
          ),
        );
      },
    );
  }
}
