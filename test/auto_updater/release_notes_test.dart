import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/auto_updater/domain/entities/release_notes.dart';
import 'package:syspulse/features/auto_updater/presentation/l10n/update_strings.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_release_notes_view.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';

/// A release body the way the workflow publishes it: GitHub's generated notes,
/// with its own compare link appended.
const String publishedBody = '''
<!-- Release notes generated using configuration in .github/release.yml -->

## What's Changed
* fix(installer): stop the running app by @ahmedshaban-blip in https://github.com/ahmedshaban-blip/SysPulse/pull/41
* feat(settings): **Back to the dashboard** by @ahmedshaban-blip in https://github.com/ahmedshaban-blip/SysPulse/pull/40
* fix(updater): read `UpdateState` once in https://github.com/ahmedshaban-blip/SysPulse/pull/39

**Full Changelog**: https://github.com/ahmedshaban-blip/SysPulse/compare/v1.4.0...v1.5.3
''';

void main() {
  test('the compare line, the comment and every url are gone', () {
    final String all = ReleaseNotes.parse(publishedBody)
        .lines
        .map((ReleaseNoteLine l) => l.text)
        .join(' | ');

    expect(all.toLowerCase(), isNot(contains('full changelog')));
    expect(all, isNot(contains('http')));
    expect(all, isNot(contains('github.com')));
    expect(all, isNot(contains('release notes generated')));
    expect(all, isNot(contains('by @')));
  });

  test('headings and bullets keep their shape, not their markers', () {
    final List<ReleaseNoteLine> lines = ReleaseNotes.parse(publishedBody).lines;

    expect(lines.first.kind, ReleaseNoteKind.heading);
    expect(lines.first.text, "What's Changed");
    expect(lines[1].kind, ReleaseNoteKind.bullet);
    expect(lines[1].text, startsWith('fix(installer): stop the running app'));
    expect(lines, hasLength(4));
  });

  test('bold and code keep their words', () {
    final List<ReleaseNoteLine> lines = ReleaseNotes.parse(publishedBody).lines;

    expect(lines[2].text, contains('**Back to the dashboard**'));
    expect(lines[3].text, contains('`UpdateState`'));
  });

  test('a body that is only a compare link has nothing to show', () {
    const String onlyLink =
        '**Full Changelog**: https://github.com/a/b/compare/v1...v2';

    expect(ReleaseNotes.parse(onlyLink).isEmpty, isTrue);
    expect(ReleaseNotes.parse('').isEmpty, isTrue);
    expect(ReleaseNotes.parse('   \n\n ').isEmpty, isTrue);
  });

  testWidgets('the dialog shows no url, no asterisk and no backtick',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(
          body: UpdateReleaseNotesView(
            notes: publishedBody,
            strings: UpdateStrings.of(AppLanguage.english),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Iterable<Text> texts = tester.widgetList<Text>(find.byType(Text));
    final String shown = texts
        .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
        .join('\n');
    expect(shown, isNot(contains('http')));
    expect(shown, isNot(contains('*')));
    expect(shown, isNot(contains('`')));
    expect(shown, contains("What's Changed"));
    expect(shown, contains('Back to the dashboard'));
  });

  testWidgets('empty notes say so instead of leaving a blank panel',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(
          body: UpdateReleaseNotesView(
            notes: '**Full Changelog**: https://github.com/a/b/compare/v1...v2',
            strings: UpdateStrings.of(AppLanguage.english),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(UpdateStrings.of(AppLanguage.english).noNotes),
      findsOneWidget,
    );
  });
}
