import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'guard_allowlist.dart';

/// Nothing a user can read is allowed to be a hardcoded English string: not in
/// Dart, and not in the native overlay, whose tray menu and floating widget are
/// just as visible as the dashboard.
void main() {
  final Directory lib = Directory('lib');
  final Directory native = Directory('windows/runner');

  /// Files that hold the translations themselves: their literals are the
  /// translations, so they are exempt from the sweep and checked for parity
  /// instead.
  bool isTranslationTable(String path) =>
      path.endsWith('_en.dart') || path.endsWith('_ar.dart');

  /// The argument positions that end up on screen.
  final List<RegExp> uiPositions = <RegExp>[
    RegExp(r'''\bText\(\s*(?:const\s+)?[rR]?['"]'''),
    RegExp(
      r'''\b(?:label|tooltip|hintText|helperText|semanticLabel|title|subtitle|message|counterText|prefixText|suffixText|errorText|labelText)\s*:\s*[rR]?['"]''',
    ),
    RegExp(r'''\b(?:SnackBar|AlertDialog|Dialog)\([^)]{0,40}[rR]?['"]'''),
    RegExp(r'''\bcontent:\s*(?:const\s+)?Text\(\s*[rR]?['"]'''),
    RegExp(r'''\b(?:title|content|text):\s*(?:const\s+)?Text\(\s*[rR]?['"]'''),
  ];

  /// A literal a user reads: it has a letter, and either a space, sentence
  /// punctuation, or a leading capital.
  bool looksLikeCopy(String literal) {
    if (literal.isEmpty) return false;
    if (allowedLiterals.contains(literal)) return false;
    // `$name.exe`: a value with an extension, not a sentence.
    if (RegExp(r'^\$\{?\w+\}?\.\w+$').hasMatch(literal)) return false;
    if (!RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(literal)) return false;
    if (RegExp(r'^[a-z0-9_]+$').hasMatch(literal)) return false;
    if (RegExp(r'^[A-Za-z0-9_./\\-]+\.(dart|exe|json|png|svg|ttf)$')
        .hasMatch(literal)) {
      return false;
    }
    return literal.contains(' ') ||
        literal.contains('.') ||
        literal.contains('!') ||
        literal.contains('?') ||
        RegExp(r'^[A-Z]').hasMatch(literal);
  }

  String literalAt(String content, int quoteIndex) {
    final String quote = content[quoteIndex];
    final int end = content.indexOf(quote, quoteIndex + 1);
    if (end < 0) return '';
    return content.substring(quoteIndex + 1, end);
  }

  int lineOf(String content, int index) =>
      '\n'.allMatches(content.substring(0, index)).length + 1;

  test('no Dart file hardcodes a string a user reads', () {
    final Set<String> violations = <String>{};
    for (final FileSystemEntity entity in lib.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (isTranslationTable(entity.path)) continue;
      final String content = entity.readAsStringSync();
      for (final RegExp position in uiPositions) {
        for (final RegExpMatch match in position.allMatches(content)) {
          final int quoteIndex = content.indexOf(
            RegExp(r'''['"]'''),
            match.start,
          );
          if (quoteIndex < 0) continue;
          final String literal = literalAt(content, quoteIndex);
          // A literal that is only a format around interpolated values is
          // data, not copy. Copy nested inside the interpolation still counts.
          final String stripped = stripInterpolations(literal);
          final bool nestedCopy = RegExp(r'''['"]([^'"]*[A-Za-z][^'"]*)['"]''')
              .allMatches(literal)
              .any((RegExpMatch inner) => looksLikeCopy(inner.group(1) ?? ''));
          if (!looksLikeCopy(stripped) && !nestedCopy) continue;
          violations.add(
            '${entity.path}:${lineOf(content, match.start)}  "$literal"',
          );
        }
      }
    }
    expect(
      violations.toList()..sort(),
      isEmpty,
      reason: 'Hardcoded UI copy in Dart:\n${(violations.toList()..sort()).join('\n')}',
    );
  });

  test('no presentation file holds an English literal anywhere', () {
    // The first check only sees literals in known UI positions, so a word
    // chosen inside a conditional would slip past it. Everything a screen can
    // reach is presentation code, so every literal there is checked.
    final Set<String> violations = <String>{};
    final RegExp doubleQuoted = RegExp(r'"((?:[^"\\]|\\.)*)"');
    final RegExp singleQuoted = RegExp(r"'((?:[^'\\]|\\.)*)'");
    for (final FileSystemEntity entity in lib.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (!entity.path.contains('/presentation/')) continue;
      if (isTranslationTable(entity.path)) continue;
      // Comments are not shown to anyone, so they are not copy.
      final String content = entity
          .readAsStringSync()
          .split('\n')
          .where((String line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      for (final RegExp pattern in <RegExp>[doubleQuoted, singleQuoted]) {
        for (final RegExpMatch match in pattern.allMatches(content)) {
          final String value = match.group(1) ?? '';
          final String stripped = stripInterpolations(value);
          if (!looksLikeCopy(stripped)) continue;
          // Import URIs are not copy.
          if (value.startsWith('package:') || value.startsWith('dart:')) {
            continue;
          }
          if (value.contains('/')) continue;
          violations.add(
            '${entity.path}:${lineOf(content, match.start)}  "$value"',
          );
        }
      }
    }
    expect(
      violations.toList()..sort(),
      isEmpty,
      reason: 'English literals in presentation code:\n'
          '${(violations.toList()..sort()).join('\n')}',
    );
  });

  test('no native file hardcodes a string a user reads', () {
    final Set<String> violations = <String>{};
    try {
      for (final FileSystemEntity entity in native.listSync(recursive: true)) {
        if (entity is! File) continue;
        if (!entity.path.endsWith('.cpp') && !entity.path.endsWith('.h')) {
          continue;
        }
        // Flutter's own runner template is generated by `flutter create` on a
        // build machine, not written by this repo, and its debug logging is not
        // UI. Only files this repo owns are checked.
        if (_generatedRunnerFiles.any(entity.path.endsWith)) continue;
        // A block the file marks as the English fallback the native surfaces
        // use before Dart pushes the chosen language is not the UI.
        final StringBuffer kept = StringBuffer();
        bool inDefaults = false;
        for (final String line
            in entity.readAsStringSync().split('\n')) {
          if (line.contains('l10n:defaults-begin')) inDefaults = true;
          if (!inDefaults) kept.writeln(line);
          if (line.contains('l10n:defaults-end')) inDefaults = false;
        }
        final String content = kept.toString();
        final RegExp literal = RegExp(r'''(?:L)?"((?:[^"\\]|\\.)*)"''');
        for (final RegExpMatch match in literal.allMatches(content)) {
          final String value = match.group(1) ?? '';
          if (value.isEmpty) continue;
          if (allowedNativeLiterals.contains(value)) continue;
          if (!RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(value)) continue;
          if (!value.contains(' ')) continue;
          // Paths, format specifiers and include-like text are not copy.
          if (value.contains('\\\\') ||
              value.contains('%') ||
              value.contains('\\n') ||
              value.startsWith('#')) {
            continue;
          }
          violations.add(
            '${entity.path}:${lineOf(content, match.start)}  "$value"',
          );
        }
      }
    } catch (error, stack) {
      // ignore: avoid_print
      print('VIOLATION scan threw: $error');
      // ignore: avoid_print
      print('VIOLATION at: ${stack.toString().split('\n').first}');
      rethrow;
    }
    for (final String violation in violations) {
      // ignore: avoid_print
      print('VIOLATION $violation');
    }
    expect(
      violations.toList()..sort(),
      isEmpty,
      reason: 'Hardcoded UI copy in native code:\n'
          '${(violations.toList()..sort()).join('\n')}',
    );
  });

  test('both languages carry the same keys', () {
    for (final String base in <String>[
      'lib/core/l10n/app_strings',
      'lib/features/settings/presentation/l10n/settings_strings',
    ]) {
      final Set<String> english = _keys('${base}_en.dart');
      final Set<String> arabic = _keys('${base}_ar.dart');
      expect(
        arabic.difference(english),
        isEmpty,
        reason: '$base: Arabic has keys English does not',
      );
      expect(
        english.difference(arabic),
        isEmpty,
        reason: '$base: English has keys Arabic does not',
      );
    }
  });

  test('every Arabic value is really Arabic and not the English text', () {
    for (final String base in <String>[
      'lib/core/l10n/app_strings',
      'lib/features/settings/presentation/l10n/settings_strings',
    ]) {
      final Map<String, String> english = _values('${base}_en.dart');
      final Map<String, String> arabic = _values('${base}_ar.dart');
      final List<String> problems = <String>[];
      for (final MapEntry<String, String> entry in arabic.entries) {
        final String value = entry.value;
        if (!RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(value)) {
          // Symbols and units ('%', '°C') read the same in both languages.
          continue;
        }
        if (value == english[entry.key]) {
          problems.add('${entry.key}: still English ("$value")');
        } else if (!RegExp(r'[\u0600-\u06FF]').hasMatch(value)) {
          problems.add('${entry.key}: no Arabic letters ("$value")');
        }
      }
      expect(problems, isEmpty, reason: '$base:\n${problems.join('\n')}');
    }
  });
}

/// The keys a translation table sets, read from its source.
Set<String> _keys(String path) => _values(path).keys.toSet();

/// `key: 'value'` pairs, in order, from a translation table's source.
Map<String, String> _values(String path) {
  final String content = File(path).readAsStringSync();
  final Map<String, String> values = <String, String>{};
  final RegExp entry = RegExp(r"""(\w+):\s*'((?:[^'\\]|\\.)*)'""");
  for (final RegExpMatch match in entry.allMatches(content)) {
    values[match.group(1)!] = match.group(2)!;
  }
  return values;
}

/// A literal with its interpolations removed, so what is left is the words the
/// developer typed rather than the values that fill them.
String stripInterpolations(String literal) {
  final StringBuffer out = StringBuffer();
  int i = 0;
  while (i < literal.length) {
    if (literal[i] == r'$' && i + 1 < literal.length) {
      if (literal[i + 1] == '{') {
        int depth = 1;
        i += 2;
        while (i < literal.length && depth > 0) {
          if (literal[i] == '{') depth++;
          if (literal[i] == '}') depth--;
          i++;
        }
        continue;
      }
      i += 1;
      while (i < literal.length &&
          RegExp(r'[A-Za-z0-9_]').hasMatch(literal[i])) {
        i++;
      }
      continue;
    }
    out.write(literal[i]);
    i++;
  }
  return out.toString();
}

/// The runner files `flutter create --platforms=windows` writes, which this
/// repo does not own.
const List<String> _generatedRunnerFiles = <String>[
  'flutter_window.cpp',
  'flutter_window.h',
  'win32_window.cpp',
  'win32_window.h',
  'utils.cpp',
  'utils.h',
  'resource.h',
];
