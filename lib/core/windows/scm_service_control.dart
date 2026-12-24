import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'scm_change_config_binding.dart';
import 'scm_constants.dart';

/// Write side of the SCM. Every method returns a Win32 error code: 0 on
/// success, otherwise the code Windows gave us, so the UI can say what
/// actually happened instead of "something failed".
class ScmServiceControl {
  ScmServiceControl();

  int start(String serviceName) =>
      _withService(serviceName, ScmConstants.serviceStart, (int handle) {
        final int ok = StartService(handle, 0, nullptr);
        return ok != 0 ? 0 : GetLastError();
      });

  int stop(String serviceName) =>
      _withService(serviceName, ScmConstants.serviceStop, (int handle) {
        final Pointer<SERVICE_STATUS> status = calloc<SERVICE_STATUS>();
        try {
          final int ok =
              ControlService(handle, ScmConstants.controlStop, status);
          return ok != 0 ? 0 : GetLastError();
        } finally {
          calloc.free(status);
        }
      });

  int changeStartType(String serviceName, int startType,
          {required bool delayed}) =>
      _withService(serviceName, ScmConstants.serviceChangeConfig, (int handle) {
        final int ok = changeServiceConfigStartType(
          handle,
          startType,
          ScmConstants.noChange,
        );
        if (ok == 0) return GetLastError();
        if (startType != ScmConstants.startAuto) return 0;
        return _setDelayedAutoStart(handle, delayed);
      });

  /// Stops the service, waits for it to actually reach STOPPED, then starts it.
  /// Windows reports the stop as accepted before the process has exited, so the
  /// wait is what makes a restart a restart instead of a race.
  Future<int> restart(String serviceName) async {
    final int stopCode = stop(serviceName);
    final bool alreadyStopped = stopCode == ScmConstants.errorServiceNotActive;
    if (stopCode != 0 && !alreadyStopped) return stopCode;
    if (!alreadyStopped) {
      final bool stopped =
          await _awaitState(serviceName, ScmConstants.stateStopped);
      if (!stopped) return ScmConstants.errorServiceCannotAcceptCtrl;
    }
    return start(serviceName);
  }

  int currentState(String serviceName) => _withService(
        serviceName,
        ScmConstants.serviceQueryStatus,
        (int handle) => _interrogate(handle),
      );

  Future<bool> _awaitState(String serviceName, int expected) async {
    for (var attempt = 0; attempt < 40; attempt++) {
      if (currentState(serviceName) == expected) return true;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return false;
  }

  int _interrogate(int handle) {
    final Pointer<SERVICE_STATUS> status = calloc<SERVICE_STATUS>();
    try {
      final int ok =
          ControlService(handle, ScmConstants.controlInterrogate, status);
      if (ok == 0) return -1;
      return status.ref.dwCurrentState;
    } finally {
      calloc.free(status);
    }
  }

  int _setDelayedAutoStart(int handle, bool delayed) {
    final Pointer<SERVICE_DELAYED_AUTO_START_INFO> info =
        calloc<SERVICE_DELAYED_AUTO_START_INFO>();
    try {
      info.ref.fDelayedAutostart = delayed ? 1 : 0;
      final int ok = ChangeServiceConfig2(
        handle,
        ScmConstants.configDelayedAutoStartInfo,
        info.cast<Uint8>(),
      );
      return ok != 0 ? 0 : GetLastError();
    } finally {
      calloc.free(info);
    }
  }

  int _withService(
      String serviceName, int access, int Function(int handle) action) {
    if (!Platform.isWindows) return ScmConstants.errorServiceDoesNotExist;
    final int manager = OpenSCManager(
      nullptr,
      nullptr,
      ScmConstants.scManagerConnect,
    );
    if (manager == 0) return GetLastError();
    final Pointer<Utf16> namePointer = serviceName.toNativeUtf16();
    try {
      final int service = OpenService(manager, namePointer, access);
      if (service == 0) return GetLastError();
      try {
        return action(service);
      } finally {
        CloseServiceHandle(service);
      }
    } finally {
      calloc.free(namePointer);
      CloseServiceHandle(manager);
    }
  }
}
