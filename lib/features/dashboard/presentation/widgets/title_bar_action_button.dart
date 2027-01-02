import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// One square icon button in the dashboard's title bar.
///
/// Every control up there is this shape, so the floating widget's button cannot
/// drift away from the ones beside it.
class TitleBarActionButton extends StatelessWidget {
  const TitleBarActionButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.isActive = false,
    this.isDestructive = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;

    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: isActive ? tokens.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 32,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: isActive
                    ? Border.all(color: tokens.primary, width: 1)
                    : null,
              ),
              child: Icon(
                icon,
                size: 16,
                color: isDestructive
                    ? tokens.accent
                    : (isActive ? tokens.primary : tokens.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
