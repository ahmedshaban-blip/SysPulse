import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'scm_constants.dart';

/// The parts of a service's configuration the Services Manager needs.
class RawServiceConfig {
  const RawServiceConfig({
    required this.startTypeCode,
    required this.logonAs,
    required this.binaryPath,
    required this.delayedAutoStart,
    required this.readable,
  });

  /// What a standard user gets when the service denies SERVICE_QUERY_CONFIG.
  static const RawServiceConfig unreadable = RawServiceConfig(
    startTypeCode: -1,
    logonAs: '',
    binaryPath: '',
    delayedAutoStart: false,
    readable: false,
  );

  final int startTypeCode;
  final String logonAs;
  final String binaryPath;
  final bool delayedAutoStart;
  final bool readable;
}

/// Reads configuration for one opened service handle.
RawServiceConfig readServiceConfig(int serviceHandle) {
  final Pointer<Uint32> needed = calloc<Uint32>();
  try {
    final Pointer<QUERY_SERVICE_CONFIG> config =
        _queryConfig(serviceHandle, needed);
    if (config == nullptr) return RawServiceConfig.unreadable;
    try {
      return RawServiceConfig(
        startTypeCode: config.ref.dwStartType,
        logonAs: _readString(config.ref.lpServiceStartName),
        binaryPath: _readString(config.ref.lpBinaryPathName),
        delayedAutoStart: _readDelayedAutoStart(serviceHandle),
        readable: true,
      );
    } finally {
      calloc.free(config);
    }
  } finally {
    calloc.free(needed);
  }
}

Pointer<QUERY_SERVICE_CONFIG> _queryConfig(
    int serviceHandle, Pointer<Uint32> needed) {
  var size = 8 * 1024;
  Pointer<Uint8> buffer = calloc<Uint8>(size);
  for (var attempt = 0; attempt < 3; attempt++) {
    final int ok = QueryServiceConfig(
        serviceHandle, buffer.cast<QUERY_SERVICE_CONFIG>(), size, needed);
    if (ok != 0) return buffer.cast<QUERY_SERVICE_CONFIG>();
    if (GetLastError() != ScmConstants.errorInsufficientBuffer) break;
    size = needed.value + 1024;
    calloc.free(buffer);
    buffer = calloc<Uint8>(size);
  }
  calloc.free(buffer);
  return nullptr;
}

bool _readDelayedAutoStart(int serviceHandle) {
  final Pointer<Uint32> needed = calloc<Uint32>();
  final Pointer<Uint8> buffer =
      calloc<Uint8>(sizeOf<SERVICE_DELAYED_AUTO_START_INFO>());
  try {
    final int ok = QueryServiceConfig2(
      serviceHandle,
      ScmConstants.configDelayedAutoStartInfo,
      buffer,
      sizeOf<SERVICE_DELAYED_AUTO_START_INFO>(),
      needed,
    );
    if (ok == 0) return false;
    return buffer
            .cast<SERVICE_DELAYED_AUTO_START_INFO>()
            .ref
            .fDelayedAutostart !=
        0;
  } finally {
    calloc.free(buffer);
    calloc.free(needed);
  }
}

String _readString(Pointer<Utf16> pointer) =>
    pointer == nullptr ? '' : pointer.toDartString();
