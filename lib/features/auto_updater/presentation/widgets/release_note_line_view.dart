import 'package:flutter/material.dart';

import '../../../../core/theme/quvlox_tokens.dart';
import '../../domain/entities/release_notes.dart';

/// One line of a release body, with its markdown read rather than printed:
/// headings are bold, bullets get a dot, **bold** and `code` keep their weight
/// and colour instead of their asterisks and backticks.
class ReleaseNoteLineView extends StatelessWidget {
  const ReleaseNoteLineView({
    super.key,
    required this.line,
    required this.baseStyle,
  });

  final ReleaseNoteLine line;
  final TextStyle baseStyle;

  static final RegExp _inline = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`|__(.+?)__');

  @override
  Widget build(BuildContext context) {
    final QuvloxTokens tokens = context.quvlox;
    final bool isHeading = line.kind == ReleaseNoteKind.heading;
    final TextStyle style = isHeading
        ? baseStyle.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          )
        : baseStyle;

    final Widget text = Text.rich(
      TextSpan(children: _spans(style, tokens)),
      style: style,
    );

    if (line.kind != ReleaseNoteKind.bullet) {
      return Padding(
        padding: EdgeInsets.only(bottom: isHeading ? 8 : 6),
        child: text,
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 6, right: 8),
            child: Icon(Icons.circle, size: 4, color: tokens.textSecondary),
          ),
          Expanded(child: text),
        ],
      ),
    );
  }

  List<InlineSpan> _spans(TextStyle style, QuvloxTokens tokens) {
    final List<InlineSpan> spans = <InlineSpan>[];
    int index = 0;
    for (final Match match in _inline.allMatches(line.text)) {
      if (match.start > index) {
        spans.add(TextSpan(text: _plain(line.text.substring(index, match.start))));
      }
      final String? bold = match.group(1) ?? match.group(3);
      final String? code = match.group(2);
      if (bold != null) {
        spans.add(
          TextSpan(
            text: bold,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      }
      if (code != null) {
        spans.add(
          TextSpan(
            text: code,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: (style.fontSize ?? 12.5) - 0.5,
              color: tokens.primary,
            ),
          ),
        );
      }
      index = match.end;
    }
    if (index < line.text.length) {
      spans.add(TextSpan(text: _plain(line.text.substring(index))));
    }
    if (spans.isEmpty) spans.add(TextSpan(text: _plain(line.text)));
    return spans;
  }

  /// A marker with no partner is noise; it is removed rather than printed.
  String _plain(String text) =>
      text.replaceAll('**', '').replaceAll('__', '').replaceAll('`', '');
}
