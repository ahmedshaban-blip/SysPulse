import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syspulse/core/theme/quvlox_tokens.dart';
import 'package:syspulse/core/windows/startup_registration_service.dart';
import 'package:syspulse/features/settings/presentation/widgets/startup_settings_dialog.dart';

class _FakeStartupService extends StartupRegistrationService {
  _FakeStartupService({String? initial, this.acceptWrites = true})
      : _command = initial,
        super(executablePath: r'C:\Program Files\SysPulse\syspulse.exe');

  String? _command;
  final bool acceptWrites;
  int writes = 0;

  @override
  Future<String?> registeredCommand() async => _command;

  @override
  Future<bool> setEnabled(bool enabled) async {
    writes++;
    if (!acceptWrites) return false;
    _command = enabled
        ? commandLineFor(r'C:\Program Files\SysPulse\syspulse.exe')
        : null;
    return true;
  }
}

void main() {
  group('StartupRegistrationService', () {
    test('registers the quoted exe with the startup argument', () {
      final service = StartupRegistrationService();
      expect(
        service.commandLineFor(r'C:\Program Files\SysPulse\syspulse.exe'),
        '"C:\\Program Files\\SysPulse\\syspulse.exe" --startup',
      );
    });

    test('matches only our own executable with the startup argument', () {
      const command = '"C:\\Program Files\\SysPulse\\syspulse.exe" --startup';
      expect(
        StartupRegistrationService.matchesExecutable(
          command,
          r'C:\Program Files\SysPulse\syspulse.exe',
        ),
        isTrue,
      );
      expect(
        StartupRegistrationService.matchesExecutable(
          command,
          r'C:\Program Files\SysPulse\other.exe',
        ),
        isFalse,
      );
      expect(
        StartupRegistrationService.matchesExecutable(
          '"C:\\Program Files\\SysPulse\\syspulse.exe"',
          r'C:\Program Files\SysPulse\syspulse.exe',
        ),
        isFalse,
      );
    });

    test('detects a startup launch from the process arguments', () {
      expect(
        StartupRegistrationService.launchedFromStartup(<String>['--startup']),
        isTrue,
      );
      expect(
        StartupRegistrationService.launchedFromStartup(<String>[]),
        isFalse,
      );
    });

    test('uses the Run key Windows actually reads at sign-in', () {
      expect(
        StartupRegistrationService.runKeyPath,
        r'Software\Microsoft\Windows\CurrentVersion\Run',
      );
      expect(StartupRegistrationService.valueName, 'SysPulse');
    });
  });

  group('startup settings surface', () {
    setUpAll(() {
      GoogleFonts.config.allowRuntimeFetching = false;
    });

    Widget host(StartupRegistrationService service) {
      return MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          extensions: <ThemeExtension<dynamic>>[QuvloxTokens.dark],
        ),
        home: Scaffold(body: StartupSettingsDialog(service: service)),
      );
    }

    testWidgets('shows the real entry and writes the toggle', (tester) async {
      final service = _FakeStartupService();
      await tester.pumpWidget(host(service));
      await tester.pumpAndSettle();

      expect(
          find.text('No Windows startup entry is registered.'), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(service.writes, 1);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(find.textContaining('Windows startup entry:'), findsOneWidget);
    });

    testWidgets('stays off and says so when Windows rejects the write',
        (tester) async {
      final service = _FakeStartupService(acceptWrites: false);
      await tester.pumpWidget(host(service));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(
        find.text('Windows did not accept the change. Nothing was saved.'),
        findsOneWidget,
      );
    });

    testWidgets('opens already on when the entry exists', (tester) async {
      final service = _FakeStartupService(
        initial: '"C:\\Program Files\\SysPulse\\syspulse.exe" --startup',
      );
      await tester.pumpWidget(host(service));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      expect(find.textContaining('Windows startup entry:'), findsOneWidget);
    });
  });
}
