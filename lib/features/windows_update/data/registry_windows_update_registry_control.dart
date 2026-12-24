import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import '../domain/repositories/windows_update_registry_control.dart';

/// The registry path Windows Update services fall back to when the SCM refuses
/// a start-type change. Same value the SCM reads: `Start`, a DWORD.
class RegistryWindowsUpdateRegistryControl
    implements WindowsUpdateRegistryControl {
  const RegistryWindowsUpdateRegistryControl();

  static const String _servicesKey = r'SYSTEM\CurrentControlSet\Services';

  @override
  Future<int?> readStart(String serviceName) async {
    if (!Platform.isWindows) return null;
    final Pointer<Utf16> path = '$_servicesKey\\$serviceName'.toNativeUtf16();
    final Pointer<HKEY> key = calloc<HKEY>();
    try {
      if (RegOpenKeyEx(HKEY_LOCAL_MACHINE, path, 0, KEY_READ, key) !=
          ERROR_SUCCESS) {
        return null;
      }
      final Pointer<Utf16> value = 'Start'.toNativeUtf16();
      final Pointer<DWORD> data = calloc<DWORD>();
      final Pointer<DWORD> size = calloc<DWORD>()..value = 4;
      final Pointer<DWORD> type = calloc<DWORD>();
      try {
        final int result = RegQueryValueEx(
          key.value,
          value,
          nullptr,
          type,
          data.cast<Uint8>(),
          size,
        );
        if (result != ERROR_SUCCESS || type.value != REG_DWORD) return null;
        return data.value;
      } finally {
        free(value);
        calloc.free(data);
        calloc.free(size);
        calloc.free(type);
      }
    } finally {
      RegCloseKey(key.value);
      free(path);
      calloc.free(key);
    }
  }

  @override
  Future<bool> writeStart(String serviceName, int startValue) async {
    if (!Platform.isWindows) return false;
    final Pointer<Utf16> path = '$_servicesKey\\$serviceName'.toNativeUtf16();
    final Pointer<HKEY> key = calloc<HKEY>();
    try {
      if (RegOpenKeyEx(
              HKEY_LOCAL_MACHINE, path, 0, KEY_READ | KEY_WRITE, key) !=
          ERROR_SUCCESS) {
        return false;
      }
      final Pointer<Utf16> value = 'Start'.toNativeUtf16();
      final Pointer<DWORD> data = calloc<DWORD>()..value = startValue;
      try {
        return RegSetValueEx(
              key.value,
              value,
              0,
              REG_DWORD,
              data.cast<Uint8>(),
              4,
            ) ==
            ERROR_SUCCESS;
      } finally {
        free(value);
        calloc.free(data);
      }
    } finally {
      RegCloseKey(key.value);
      free(path);
      calloc.free(key);
    }
  }
}
