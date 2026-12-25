import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/startup_registration_service.dart';
import 'package:syspulse/features/settings/domain/entities/startup_status.dart';

/// Runs only on Windows, where it creates the real logon task from our own XML,
/// reads it back and deletes it again. Nothing else can create a scheduled task,
/// so this is the only check of the task definition against real Windows: the
/// run level and the battery condition are exactly the two things that decided
/// whether the app ever started at sign-in.
void main() {
  test(
    'Windows accepts the task we write, elevated, and starts it on battery',
    () async {
      final StartupRegistrationService service = StartupRegistrationService(
        executablePath: Platform.resolvedExecutable,
      );

      await service.setEnabled(false);
      addTearDown(() async {
        await service.setEnabled(false);
      });

      expect(
        await service.setEnabled(true),
        isTrue,
        reason: 'schtasks refused the task definition we write',
      );

      final StartupStatus status = await service.status();
      expect(status.health, StartupHealth.healthy);
      expect(
        status.highestPrivilege,
        isTrue,
        reason: 'the task does not run with the administrator token',
      );
      expect(
        status.startsOnBattery,
        isTrue,
        reason: 'Windows would still skip the task on battery power',
      );
    },
    skip: Platform.isWindows ? false : 'Windows only: creates a real task',
  );
}
