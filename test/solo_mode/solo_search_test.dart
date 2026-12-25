import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/features/solo_mode/domain/entities/solo_group.dart';
import 'package:syspulse/features/solo_mode/presentation/l10n/solo_mode_strings_en.dart';
import 'package:syspulse/features/solo_mode/presentation/widgets/solo_mode_list.dart';

/// Finding an app by typing, and picking it without touching the mouse.
void main() {
  final List<SoloGroup> groups = <SoloGroup>[
    const SoloGroup(
      executableName: 'brave.exe',
      pids: <int>[100],
      isSelected: false,
      isAllowed: false,
      isProtected: false,
    ),
    const SoloGroup(
      executableName: 'discord.exe',
      pids: <int>[102],
      isSelected: false,
      isAllowed: false,
      isProtected: false,
    ),
    const SoloGroup(
      executableName: 'explorer.exe',
      pids: <int>[106],
      isSelected: false,
      isAllowed: false,
      isProtected: false,
    ),
  ];

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  Future<List<String>> pumpList(
    WidgetTester tester, {
    ValueChanged<String>? onToggle,
  }) async {
    final List<String> picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(
          body: SizedBox(
            height: 400,
            child: SoloModeList(
              groups: groups,
              strings: englishSoloModeStrings,
              onToggle: onToggle ?? picked.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return picked;
  }

  testWidgets('typing filters the list by name', (WidgetTester tester) async {
    await pumpList(tester);
    expect(find.text('brave.exe'), findsOneWidget);
    expect(find.text('discord.exe'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'dis');
    await tester.pumpAndSettle();

    expect(find.text('discord.exe'), findsOneWidget);
    expect(find.text('brave.exe'), findsNothing);
    expect(find.text('explorer.exe'), findsNothing);
  });

  testWidgets('an empty result says so instead of showing a blank list',
      (WidgetTester tester) async {
    await pumpList(tester);

    await tester.enterText(find.byType(TextField), 'nothing-like-this');
    await tester.pumpAndSettle();

    expect(find.text(englishSoloModeStrings.noMatches), findsOneWidget);
  });

  testWidgets('the arrow keys move and Enter picks the highlighted app',
      (WidgetTester tester) async {
    final List<String> picked = await pumpList(tester);

    await tester.enterText(find.byType(TextField), 'e');
    await tester.pumpAndSettle();
    // brave, discord and explorer all contain an "e": three rows, one down.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(picked, hasLength(1));
    expect(picked.single, 'discord.exe');
  });

  testWidgets('Enter on the first row picks it, with no arrow key pressed',
      (WidgetTester tester) async {
    final List<String> picked = await pumpList(tester);

    await tester.enterText(find.byType(TextField), 'brave');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(picked, <String>['brave.exe']);
  });
}
