import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

/// Owns SysPulse's own "start with Windows" entry.
///
/// The entry is the real `HKCU\Software\Microsoft\Windows\CurrentVersion\Run`
/// value, so the Settings toggle always reports what Windows will actually do
/// at sign-in, not a cached preference. The registered command line carries
/// [startupArgument], which tells `main()` to come up with the floating widget
/// on screen and the dashboard closed.
class StartupRegistrationService {
  StartupRegistrationService({String? executablePath})
      : _executablePath = executablePath;

  static const String valueName = 'SysPulse';
  static const String runKeyPath =
      r'Software\Microsoft\Windows\CurrentVersion\Run';
  static const String startupArgument = '--startup';

  final String? _executablePath;

  String get executablePath => _executablePath ?? Platform.resolvedExecutable;

  /// The exact command line written to the Run value.
  String commandLineFor(String executable) =>
      '"${executable.trim()}" $startupArgument';

  /// True when [commandLine] launches [executable] with the startup argument.
  static bool matchesExecutable(String commandLine, String executable) {
    final quoted = '"${executable.trim()}"';
    final normalized = commandLine.trim();
    if (!normalized.toLowerCase().startsWith(quoted.toLowerCase())) {
      return false;
    }
    return normalized.toLowerCase().contains(startupArgument);
  }

  /// Reads the Run value. Returns the registered command line, or null when the
  /// app does not start with Windows.
  Future<String?> registeredCommand() async {
    if (!Platform.isWindows) return null;

    final subKeyPtr = runKeyPath.toNativeUtf16();
    final hKeyPtr = calloc<HKEY>();
    try {
      if (RegOpenKeyEx(HKEY_CURRENT_USER, subKeyPtr, 0, KEY_READ, hKeyPtr) !=
          ERROR_SUCCESS) {
        return null;
      }
      final hKey = hKeyPtr.value;
      final namePtr = valueName.toNativeUtf16();
      final dataBuf = calloc<Uint8>(4096);
      final dataLen = calloc<DWORD>()..value = 4096;
      final typePtr = calloc<DWORD>();
      try {
        final result = RegQueryValueEx(
          hKey,
          namePtr,
          nullptr,
          typePtr,
          dataBuf,
          dataLen,
        );
        if (result != ERROR_SUCCESS || dataLen.value == 0) return null;
        if (typePtr.value != REG_SZ && typePtr.value != REG_EXPAND_SZ) {
          return null;
        }
        final raw = dataBuf.cast<Utf16>().toDartString().trim();
        return raw.isEmpty ? null : raw;
      } finally {
        free(namePtr);
        calloc.free(dataBuf);
        calloc.free(dataLen);
        calloc.free(typePtr);
      }
    } finally {
      RegCloseKey(hKeyPtr.value);
      free(subKeyPtr);
      calloc.free(hKeyPtr);
    }
  }

  Future<bool> isEnabled() async => (await registeredCommand()) != null;

  /// Creates or removes the Run value. Returns true only when the registry
  /// write succeeded, so callers can re-read instead of assuming.
  Future<bool> setEnabled(bool enabled) async {
    if (!Platform.isWindows) return false;

    final subKeyPtr = runKeyPath.toNativeUtf16();
    final hKeyPtr = calloc<HKEY>();
    Pointer<Utf16>? namePtr;
    Pointer<Utf16>? dataPtr;
    try {
      if (RegCreateKeyEx(
            HKEY_CURRENT_USER,
            subKeyPtr,
            0,
            nullptr,
            REG_OPTION_NON_VOLATILE,
            KEY_READ | KEY_WRITE,
            nullptr,
            hKeyPtr,
            nullptr,
          ) !=
          ERROR_SUCCESS) {
        return false;
      }
      final hKey = hKeyPtr.value;
      namePtr = valueName.toNativeUtf16();

      if (!enabled) {
        final result = RegDeleteValue(hKey, namePtr);
        return result == ERROR_SUCCESS || result == ERROR_FILE_NOT_FOUND;
      }

      final command = commandLineFor(executablePath);
      dataPtr = command.toNativeUtf16();
      final byteLength = (command.length + 1) * 2;
      final result = RegSetValueEx(
        hKey,
        namePtr,
        0,
        REG_SZ,
        dataPtr.cast<Uint8>(),
        byteLength,
      );
      return result == ERROR_SUCCESS;
    } finally {
      if (namePtr != null) free(namePtr);
      if (dataPtr != null) free(dataPtr);
      RegCloseKey(hKeyPtr.value);
      free(subKeyPtr);
      calloc.free(hKeyPtr);
    }
  }

  /// True when this process was started by the Run entry.
  static bool launchedFromStartup(List<String> arguments) =>
      arguments.contains(startupArgument);
}
