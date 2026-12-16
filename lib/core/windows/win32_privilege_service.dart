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

  /// Relaunches SysPulse with UAC elevation (`runas`).
  /// Returns `true` if the UAC prompt was accepted and child launched.
  Future<bool> requestAdminElevation() async {
    if (!Platform.isWindows) return false;
    if (isElevated()) return true;

    final verbPtr = 'runas'.toNativeUtf16();
    final exePtr = Platform.resolvedExecutable.toNativeUtf16();
    final paramsPtr = ''.toNativeUtf16();

    try {
      final result = ShellExecute(
        NULL,
        verbPtr,
        exePtr,
        paramsPtr,
        nullptr,
        SW_SHOWNORMAL,
      );
      if (result > 32) {
        exit(0);
      }
      return false;
    } finally {
      calloc.free(verbPtr);
      calloc.free(exePtr);
      calloc.free(paramsPtr);
    }
  }
}
