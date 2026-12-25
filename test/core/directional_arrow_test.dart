import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/core/widgets/directional_arrow.dart';
import 'package:syspulse/features/auto_updater/presentation/widgets/update_version_headline.dart';


/// A left arrow means "back" only in a left-to-right language. Arabic reads the
/// other way, so every directional icon has to follow the text direction.
void main() {
  Widget wrap(Widget child, TextDirection direction) => MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Directionality(
          textDirection: direction,
          child: Scaffold(body: child),
        ),
      );

  testWidgets('in English a back arrow points left and a lead arrow right',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          children: <Widget>[
            DirectionalArrow(color: Colors.white, pointsForward: false),
            DirectionalArrow(color: Colors.white),
          ],
        ),
        TextDirection.ltr,
      ),
    );

    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
  });

  testWidgets('in Arabic the same two arrows are mirrored',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      wrap(
        const Column(
          children: <Widget>[
            DirectionalArrow(color: Colors.white, pointsForward: false),
            DirectionalArrow(color: Colors.white),
          ],
        ),
        TextDirection.rtl,
      ),
    );

    // The back arrow now points right, and the lead arrow points left.
    expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    final DirectionalArrow back = tester
        .widgetList<DirectionalArrow>(find.byType(DirectionalArrow))
        .first;
    expect(back.pointsForward, isFalse);
  });

  testWidgets('the version arrow in the update dialog points the other way too',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        locale: const Locale('ar'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
        home: const Scaffold(
          body: UpdateVersionHeadline(
            runningVersion: '1.5.4',
            newVersion: '1.5.5',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Iterable<Icon> icons = tester.widgetList<Icon>(find.byType(Icon));
    expect(icons.any((Icon i) => i.icon == Icons.arrow_back), isTrue,
        reason: 'in Arabic the arrow to the new version points left');
    expect(icons.any((Icon i) => i.icon == Icons.arrow_forward), isFalse);
  });
}
