import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

final class _TokenElevation extends Struct {
  @Uint32()
  external int tokenIsElevated;
}

/// Inspects current Windows token elevation (UAC Administrator status)
/// and triggers graceful elevation prompts when required for system-level
/// actions (IFEO Registry Lock, C:\Windows\Temp, Prefetch).
class Win32PrivilegeService {
  static const int _tokenElevationInfoClass = 20; // TokenElevation

  bool isElevated() {
    if (!Platform.isWindows) return false;

    final tokenHandlePtr = calloc<HANDLE>();
    final elevationPtr = calloc<_TokenElevation>();
    final returnLengthPtr = calloc<DWORD>();

    try {
      final opened = OpenProcessToken(
        GetCurrentProcess(),
        TOKEN_QUERY,
        tokenHandlePtr,
      );
      if (opened == 0) return false;

      final tokenHandle = tokenHandlePtr.value;
      try {
        final success = GetTokenInformation(
          tokenHandle,
          _tokenElevationInfoClass,
          elevationPtr,
          sizeOf<_TokenElevation>(),
          returnLengthPtr,
        );
        if (success == 0) return false;
        return elevationPtr.ref.tokenIsElevated != 0;
      } finally {
        CloseHandle(tokenHandle);
      }
    } finally {
      calloc.free(tokenHandlePtr);
      calloc.free(elevationPtr);
      calloc.free(returnLengthPtr);
    }
  }

  /// Reports the elevation this process actually runs with.
  ///
  /// SysPulse's own manifest asks Windows for `requireAdministrator`, so every
  /// launch already holds an elevated token. There is deliberately no relaunch
  /// here: spawning a second copy with `runas` started a child that found the
  /// single-instance mutex held, handed the request to the parent and exited
  /// while the parent exited too, which is how Restore used to close the app.
  /// Callers that need admin now get the token state and, when it is missing,
  /// refuse the action instead of restarting the process.
  Future<bool> requestAdminElevation() async => isElevated();
}
