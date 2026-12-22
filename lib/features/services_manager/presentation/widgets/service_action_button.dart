import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';

/// Small pill button used inside table rows. Filled for Start, outlined for the
/// rest, so a stopped service has exactly one obvious action.
class ServiceActionButton extends StatelessWidget {
  const ServiceActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.filled = false,
    super.key,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final Color foreground = filled ? tokens.onPrimary : tokens.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: filled ? tokens.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: filled
                ? tokens.primary
                : tokens.primary.withValues(alpha: 0.55),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 11, color: foreground),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
