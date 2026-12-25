import 'package:flutter_test/flutter_test.dart';
import 'package:syspulse/core/windows/scm_constants.dart';
import 'package:syspulse/features/services_manager/data/win32_services_repository.dart';
import 'package:syspulse/features/services_manager/domain/entities/service_action_result.dart';
import 'package:syspulse/features/services_manager/domain/entities/windows_service.dart';
import 'package:syspulse/features/services_manager/presentation/cubit/service_action_messages.dart';
import 'package:syspulse/features/services_manager/presentation/l10n/service_strings_en.dart';

/// A refused service action has to say why, not just that it was refused.
void main() {
  const WindowsService service = WindowsService(
    name: 'AdvancedSystemCareService19',
    displayName: 'Advanced SystemCare Service 19',
    runState: ServiceRunState.running,
    startType: ServiceStartType.automatic,
    delayedAutoStart: false,
    logonAs: 'LocalSystem',
    processId: 4242,
    binaryPath: r'C:\Program Files (x86)\IObit\Advanced SystemCare\ASCService.exe',
    isDriver: false,
  );

  test('a service that refuses the control says who refuses and what to do', () {
    final ServiceActionResult result =
        mapWin32Result(ScmConstants.errorServiceCannotAcceptCtrl);
    expect(result.outcome, ServiceActionOutcome.cannotAcceptControl);

    final String message =
        ServiceActionMessages.failure(result, service, englishServiceStrings);

    expect(message, contains('Advanced SystemCare Service 19'));
    expect(message, contains('1061'));
    expect(message.toLowerCase(), contains('protection'));
    expect(message.toLowerCase(), isNot(contains('cannot control')));
  });

  test('1052 is the same answer to the user as a refusal', () {
    final ServiceActionResult result =
        mapWin32Result(ScmConstants.errorInvalidServiceControl);

    expect(result.outcome, ServiceActionOutcome.cannotAcceptControl);
  });

  test('access denied still says access denied, not protection', () {
    final ServiceActionResult result =
        mapWin32Result(ScmConstants.errorAccessDenied);

    expect(result.outcome, ServiceActionOutcome.accessDenied);
    final String message =
        ServiceActionMessages.failure(result, service, englishServiceStrings);
    expect(message, isNot(contains('protection')));
  });
}
