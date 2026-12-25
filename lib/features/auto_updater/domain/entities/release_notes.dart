import 'package:equatable/equatable.dart';

/// What one line of a release body is.
enum ReleaseNoteKind { heading, bullet, paragraph }

/// One cleaned line: the markers are gone, the words are the publisher's.
class ReleaseNoteLine extends Equatable {
  const ReleaseNoteLine({required this.kind, required this.text});

  final ReleaseNoteKind kind;
  final String text;

  @override
  List<Object?> get props => <Object?>[kind, text];
}

/// A release body as the dialog should show it.
///
/// GitHub writes the body as markdown and appends its own compare link. The
/// dialog shows a product, not a mirror of the repository: this drops the
/// auto-appended "Full Changelog" line, every bare URL, HTML comments and tag
/// wrappers, and keeps the headings and bullets people actually read.
class ReleaseNotes extends Equatable {
  const ReleaseNotes(this.lines);

  final List<ReleaseNoteLine> lines;

  bool get isEmpty => lines.isEmpty;

  static final RegExp _comment = RegExp(r'<!--.*?-->', dotAll: true);
  static final RegExp _htmlTag = RegExp(r'<[^>]*>');
  static final RegExp _url = RegExp(r'https?://\S+');
  static final RegExp _bareDomain = RegExp(r'(?:www\.)?github\.com/\S+');
  static final RegExp _attribution =
      RegExp(r'\s+by\s+@[A-Za-z0-9-]+\s+in\s*$');
  static final RegExp _heading = RegExp(r'^#{1,6}\s+');
  static final RegExp _bullet = RegExp(r'^[-*+]\s+');

  static ReleaseNotes parse(String raw) {
    final String body = raw.replaceAll(_comment, '');
    final List<ReleaseNoteLine> lines = <ReleaseNoteLine>[];
    for (final String source in body.split('\n')) {
      final ReleaseNoteLine? line = _parseLine(source);
      if (line != null) lines.add(line);
    }
    return ReleaseNotes(lines);
  }

  static ReleaseNoteLine? _parseLine(String source) {
    String text = source.replaceAll(_htmlTag, ' ').trim();
    if (text.isEmpty) return null;
    if (text.toLowerCase().contains('full changelog')) return null;

    ReleaseNoteKind kind = ReleaseNoteKind.paragraph;
    if (_heading.hasMatch(text)) {
      kind = ReleaseNoteKind.heading;
      text = text.replaceFirst(_heading, '');
    } else if (_bullet.hasMatch(text)) {
      kind = ReleaseNoteKind.bullet;
      text = text.replaceFirst(_bullet, '');
    }

    text = text.replaceAll(_url, '');
    text = text.replaceAll(_bareDomain, '');
    text = text.replaceFirst(_attribution, '');
    text = text.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    text = _trimSeparators(text);
    if (text.isEmpty) return null;
    return ReleaseNoteLine(kind: kind, text: text);
  }

  /// A URL taken out of the middle of a line can leave "fix x ( )" or a
  /// trailing dash behind; those read like a mistake.
  static String _trimSeparators(String text) {
    String result = text;
    while (result.endsWith(' -') ||
        result.endsWith(' (') ||
        result.endsWith(' in') ||
        result.endsWith(',') ||
        result.endsWith(':')) {
      result = result.substring(0, result.length - (result.endsWith(' (') ? 2 : 1)).trim();
    }
    return result;
  }

  @override
  List<Object?> get props => <Object?>[lines];
}
