import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../../../core/widgets/directional_arrow.dart';

/// `running → available`, in the monospace face the metrics use.
class UpdateVersionHeadline extends StatelessWidget {
  const UpdateVersionHeadline({
    super.key,
    required this.runningVersion,
    required this.newVersion,
  });

  final String runningVersion;
  final String newVersion;

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    return Row(
      children: <Widget>[
        Text(
          runningVersion,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 13,
            color: tokens.textSecondary,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: DirectionalArrow(
            size: 14,
            color: tokens.textSecondary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: tokens.successSubtle,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            newVersion,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.success,
            ),
          ),
        ),
      ],
    );
  }
}
