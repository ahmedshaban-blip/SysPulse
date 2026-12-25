import 'package:flutter/material.dart';

import '../../../../core/l10n/app_strings_context.dart';
import '../../../../core/theme/quvlox_tokens.dart';
import '../l10n/solo_mode_strings.dart';
import '../../domain/entities/solo_group.dart';

/// One app on the page: its name, how many processes, and whether it is kept.
class SoloGroupRow extends StatelessWidget {
  const SoloGroupRow({
    super.key,
    required this.group,
    required this.onTap,
    this.isHighlighted = false,
  });

  final SoloGroup group;
  final VoidCallback? onTap;

  /// Set while the arrow keys are standing on this row.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final SoloModeStrings strings = SoloModeStrings.of(languageOf(context));
    final QuvloxTokens tokens = context.quvlox;
    return Material(
      color: isHighlighted ? tokens.surfaceElevated : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: isHighlighted
            ? BorderSide(color: tokens.primary)
            : BorderSide.none,
      ),
      child: Opacity(
        opacity: group.isProtected ? 0.55 : 1,
        child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        onTap: group.isProtected ? null : onTap,
        leading: Icon(
          group.isKept ? Icons.check_box : Icons.check_box_outline_blank,
          size: 18,
          color: group.isKept ? tokens.primary : tokens.textSecondary,
        ),
        title: Text(
          group.executableName,
          style: TextStyle(fontSize: 13, color: tokens.textPrimary),
        ),
        subtitle: Text(
          group.isProtected
              ? strings.protectedNote
              : '${group.pids.length} '
                  '${group.pids.length == 1 ? 'process' : 'processes'}',
            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
          ),
        ),
      ),
    );
  }
}
