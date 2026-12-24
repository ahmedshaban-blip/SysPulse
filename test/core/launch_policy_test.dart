import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/app/launch_policy.dart';
import 'package:syspulse/core/windows/single_instance_mutex.dart';

/// The two switches that used to store a value and change nothing.
void main() {
  group('second launch', () {
    test('a second copy hands over when single instance is on', () {
      expect(
        decideSecondLaunch(alreadyRunning: true, singleInstanceEnabled: true),
        SecondLaunchDecision.handOffToRunningInstance,
      );
    });

    test('a second copy opens its own window when the setting is off', () {
      expect(
        decideSecondLaunch(alreadyRunning: true, singleInstanceEnabled: false),
        SecondLaunchDecision.proceed,
      );
    });

    test('the first copy always proceeds', () {
      for (final bool setting in <bool>[true, false]) {
        expect(
          decideSecondLaunch(
            alreadyRunning: false,
            singleInstanceEnabled: setting,
          ),
          SecondLaunchDecision.proceed,
        );
      }
    });
  });

  group('start minimized', () {
    test('a startup launch with the setting on opens the widget', () {
      expect(
        shouldStartMinimized(
          launchedFromStartup: true,
          startMinimizedSetting: true,
        ),
        isTrue,
      );
    });

    test('a startup launch with the setting off shows the dashboard', () {
      expect(
        shouldStartMinimized(
          launchedFromStartup: true,
          startMinimizedSetting: false,
        ),
        isFalse,
      );
    });

    test('a normal launch always shows the dashboard', () {
      expect(
        shouldStartMinimized(
          launchedFromStartup: false,
          startMinimizedSetting: true,
        ),
        isFalse,
      );
    });
  });

  test('the mutex really reports a second holder', () {
    final SingleInstanceMutex first = SingleInstanceMutex.acquire();
    final SingleInstanceMutex second = SingleInstanceMutex.acquire();
    if (!Platform.isWindows) {
      // No kernel mutex off Windows; the launch policy is what is testable here.
      expect(first.isHeld, isFalse);
      return;
    }
    expect(first.isHeld, isTrue);
    expect(first.alreadyExisted, isFalse,
        reason: 'the first holder creates the name');
    expect(second.alreadyExisted, isTrue,
        reason: 'the second holder must see the first one');
  });
}
