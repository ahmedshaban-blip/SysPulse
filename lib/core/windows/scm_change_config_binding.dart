import 'dart:ffi';

import 'package:ffi/ffi.dart';

typedef _ChangeServiceConfigWNative = Int32 Function(
  IntPtr hService,
  Uint32 dwServiceType,
  Uint32 dwStartType,
  Uint32 dwErrorControl,
  Pointer<Utf16> lpBinaryPathName,
  Pointer<Utf16> lpLoadOrderGroup,
  Pointer<Uint32> lpdwTagId,
  Pointer<Utf16> lpDependencies,
  Pointer<Utf16> lpServiceStartName,
  Pointer<Utf16> lpPassword,
  Pointer<Utf16> lpDisplayName,
);

typedef _ChangeServiceConfigWDart = int Function(
  int hService,
  int dwServiceType,
  int dwStartType,
  int dwErrorControl,
  Pointer<Utf16> lpBinaryPathName,
  Pointer<Utf16> lpLoadOrderGroup,
  Pointer<Uint32> lpdwTagId,
  Pointer<Utf16> lpDependencies,
  Pointer<Utf16> lpServiceStartName,
  Pointer<Utf16> lpPassword,
  Pointer<Utf16> lpDisplayName,
);

final DynamicLibrary _advapi32 = DynamicLibrary.open('advapi32.dll');

final _ChangeServiceConfigWDart _changeServiceConfig = _advapi32
    .lookupFunction<_ChangeServiceConfigWNative, _ChangeServiceConfigWDart>(
  'ChangeServiceConfigW',
);

/// Changes only the start type of an already opened service handle.
///
/// The `win32` package exposes ChangeServiceConfig2 but not
/// ChangeServiceConfig, and the latter is the only way to move a service
/// between Automatic, Manual and Disabled. Everything else is left untouched by
/// passing SERVICE_NO_CHANGE.
int changeServiceConfigStartType(
    int serviceHandle, int startType, int noChange) {
  return _changeServiceConfig(
    serviceHandle,
    noChange,
    startType,
    noChange,
    nullptr,
    nullptr,
    nullptr,
    nullptr,
    nullptr,
    nullptr,
    nullptr,
  );
}
