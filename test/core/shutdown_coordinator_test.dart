import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/app/shutdown_coordinator.dart';
import 'package:syspulse/core/app/shutdown_effects.dart';

/// Records the shutdown in order, and counts how many times the process would
/// have been ended, which must be exactly once.
class _FakeEffects implements ShutdownEffects {
  final List<String> calls = <String>[];
  int exits = 0;
  bool throwOnDestroy = false;

  @override
  Future<void> resumeSuspendedProcesses() async => calls.add('resume');

  @override
  Future<void> destroyWindows() async {
    calls.add('destroy');
    if (throwOnDestroy) throw StateError('no window manager');
  }

  @override
  void exitApplication() {
    calls.add('exit');
    exits++;
  }
}

void main() {
  late _FakeEffects effects;
  late ShutdownCoordinator coordinator;

  setUp(() {
    effects = _FakeEffects();
    coordinator = ShutdownCoordinator(effects: effects);
  });

  test('closing a visible window only hides it to the tray', () async {
    final CloseOutcome outcome =
        await coordinator.handleWindowClose(windowVisible: true);

    expect(outcome, CloseOutcome.hidToTray);
    expect(effects.calls, isEmpty);
    expect(coordinator.isShuttingDown, isFalse);
  });

  test('closing an already hidden window quits, in the safe order', () async {
    final CloseOutcome outcome =
        await coordinator.handleWindowClose(windowVisible: false);

    expect(outcome, CloseOutcome.shuttingDown);
    expect(effects.calls, <String>['resume', 'destroy', 'exit']);
    expect(effects.exits, 1);
    expect(coordinator.isShuttingDown, isTrue);
  });

  test('the tray Exit runs the same shutdown as a close request', () async {
    await coordinator.requestExit();

    expect(effects.calls, <String>['resume', 'destroy', 'exit']);
  });

  test('a second request while shutting down does nothing again', () async {
    await coordinator.requestExit();
    await coordinator.requestExit();
    await coordinator.handleWindowClose(windowVisible: false);

    expect(effects.exits, 1);
    expect(effects.calls.where((String call) => call == 'resume'), hasLength(1));
  });

  test('the process still ends when the window refuses to go away', () async {
    effects.throwOnDestroy = true;

    await expectLater(coordinator.requestExit(), throwsStateError);

    expect(effects.calls, <String>['resume', 'destroy', 'exit']);
    expect(effects.exits, 1);
    expect(coordinator.isShuttingDown, isTrue);
  });

  test('a close request after shutdown is not treated as a hide', () async {
    await coordinator.requestExit();

    expect(
      await coordinator.handleWindowClose(windowVisible: true),
      CloseOutcome.shuttingDown,
    );
  });
}
