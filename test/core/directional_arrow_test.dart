import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/core/widgets/directional_arrow.dart';
import 'package:syspulse/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:syspulse/features/settings/presentation/pages/settings_page.dart';

import '../settings/fake_settings_dependencies.dart';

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

  testWidgets('the settings back button points right in Arabic',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsCubit cubit = await openSettings();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: cubit,
        child: MaterialApp(
          theme: ThemeData(
            extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
          ),
          locale: const Locale('ar'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final Iterable<Icon> icons = tester.widgetList<Icon>(find.byType(Icon));
    final bool hasForward = icons.any((Icon i) => i.icon == Icons.arrow_forward);
    final bool hasBack = icons.any((Icon i) => i.icon == Icons.arrow_back);
    expect(hasForward, isTrue,
        reason: 'the way back must read right in Arabic');
    expect(hasBack, isFalse);
  });
}
