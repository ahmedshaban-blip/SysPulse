import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/l10n/app_strings.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/dashboard/presentation/widgets/widget_mode_chooser.dart';
import 'package:syspulse/features/settings/domain/entities/app_language.dart';
import 'package:syspulse/features/settings/domain/entities/widget_layer_mode.dart';

/// The chooser is the widget button's menu: two places, one ticked, and a pick
/// reported upwards. It holds no state of its own.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(
    WidgetTester tester, {
    required WidgetLayerMode mode,
    required ValueChanged<WidgetLayerMode> onPicked,
    AppLanguage language = AppLanguage.english,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(
          body: WidgetModeChooser(
            mode: mode,
            strings: AppStrings.of(language),
            onPicked: onPicked,
          ),
        ),
      ),
    );
  }

  testWidgets('both places are offered, with the saved one ticked',
      (WidgetTester tester) async {
    await pump(
      tester,
      mode: WidgetLayerMode.alwaysOnTop,
      onPicked: (WidgetLayerMode _) {},
    );

    expect(find.text('Widget stays'), findsOneWidget);
    expect(find.text('Above all windows'), findsOneWidget);
    expect(find.text('On the desktop only'), findsOneWidget);
    expect(find.text('Stays visible over every app'), findsOneWidget);
    expect(find.text('Normal windows cover it'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('picking the other place reports that one',
      (WidgetTester tester) async {
    final List<WidgetLayerMode> picked = <WidgetLayerMode>[];
    await pump(
      tester,
      mode: WidgetLayerMode.alwaysOnTop,
      onPicked: picked.add,
    );

    await tester.tap(find.text('On the desktop only'));
    await tester.pumpAndSettle();

    expect(picked, <WidgetLayerMode>[WidgetLayerMode.desktopOnly]);
  });

  testWidgets('the tick follows the stored value, not the last click',
      (WidgetTester tester) async {
    await pump(
      tester,
      mode: WidgetLayerMode.desktopOnly,
      onPicked: (WidgetLayerMode _) {},
    );

    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    final Finder ticked = find.ancestor(
      of: find.byIcon(Icons.check_rounded),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: ticked.first, matching: find.text('On the desktop only')),
      findsOneWidget,
    );
  });

  testWidgets('the words are the Arabic ones when the app is in Arabic',
      (WidgetTester tester) async {
    await pump(
      tester,
      mode: WidgetLayerMode.alwaysOnTop,
      onPicked: (WidgetLayerMode _) {},
      language: AppLanguage.arabic,
    );

    expect(find.text('مكان الويدجت'), findsOneWidget);
    expect(find.text('فوق كل النوافذ'), findsOneWidget);
    expect(find.text('على سطح المكتب فقط'), findsOneWidget);
  });
}
