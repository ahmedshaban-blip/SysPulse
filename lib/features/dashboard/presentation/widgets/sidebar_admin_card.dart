import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../../../app_blocker/presentation/cubit/blocker_cubit.dart';
import '../../../app_blocker/presentation/cubit/blocker_state.dart';

/// Elevation state at the bottom of the sidebar, with the UAC entry point.
class SidebarAdminCard extends StatelessWidget {
  const SidebarAdminCard({super.key});

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return BlocBuilder<BlockerCubit, BlockerState>(
      builder: (BuildContext context, BlockerState blockState) {
        final bool isAdmin = blockState.isAdminElevated;
        return Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: tokens.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(
                    isAdmin
                        ? Icons.verified_user_outlined
                        : Icons.admin_panel_settings_outlined,
                    size: 16,
                    color: isAdmin ? tokens.success : tokens.warning,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAdmin
                        ? context.appStrings.adminElevatedCard
                        : context.appStrings.standardUserCard,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isAdmin
                    ? context.appStrings.adminCardNote
                    : context.appStrings.standardCardNote,
                style: TextStyle(fontSize: 11, color: tokens.textSecondary),
              ),
              if (!isAdmin) ...<Widget>[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () =>
                        context.read<BlockerCubit>().requestAdminElevation(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primary,
                      side: BorderSide(color: tokens.primary),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: Text(
                      context.appStrings.elevateUac,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
