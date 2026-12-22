import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'registry_values.dart';

typedef _RegEnumKeyExWNative = Int32 Function(
  IntPtr hKey,
  Uint32 dwIndex,
  Pointer<Utf16> lpName,
  Pointer<Uint32> lpcchName,
  Pointer<Uint32> lpReserved,
  Pointer<Utf16> lpClass,
  Pointer<Uint32> lpcchClass,
  Pointer<FILETIME> lpftLastWriteTime,
);

typedef _RegEnumKeyExWDart = int Function(
  int hKey,
  int dwIndex,
  Pointer<Utf16> lpName,
  Pointer<Uint32> lpcchName,
  Pointer<Uint32> lpReserved,
  Pointer<Utf16> lpClass,
  Pointer<Uint32> lpcchClass,
  Pointer<FILETIME> lpftLastWriteTime,
);

/// Read-only registry helper: list subkeys, read values.
///
/// Both registry views are addressable, which matters for the uninstall keys:
/// a 64-bit process sees the 64-bit view by default, so the WOW6432Node copy
/// has to be read explicitly.
class RegistryKeyReader {
  RegistryKeyReader() {
    _values = RegistryValues();
    _enumKey = DynamicLibrary.open('advapi32.dll')
        .lookupFunction<_RegEnumKeyExWNative, _RegEnumKeyExWDart>(
      'RegEnumKeyExW',
    );
  }

  static const int keyRead = 0x20019;
  static const int wow64Key64 = 0x0100;
  static const int wow64Key32 = 0x0200;

  late final RegistryValues _values;
  late final _RegEnumKeyExWDart _enumKey;

  List<String> subKeyNames(int hive, String path, {bool view64 = true}) {
    final List<String> names = <String>[];
    final int? root = _open(hive, path, view64: view64);
    if (root == null) return names;
    final Pointer<Utf16> nameBuffer = calloc<Utf16>(512);
    final Pointer<Uint32> nameLength = calloc<Uint32>();
    try {
      for (var index = 0; index < 4096; index++) {
        nameLength.value = 512;
        final int result = _enumKey(
          root,
          index,
          nameBuffer,
          nameLength,
          nullptr,
          nullptr,
          nullptr,
          nullptr,
        );
        if (result != ERROR_SUCCESS) break;
        names.add(nameBuffer.toDartString());
      }
      return names;
    } finally {
      calloc.free(nameBuffer);
      calloc.free(nameLength);
      RegCloseKey(root);
    }
  }

  Map<String, Object> values(int hive, String path, {bool view64 = true}) {
    final int? key = _open(hive, path, view64: view64);
    if (key == null) return const <String, Object>{};
    try {
      return _values.read(key);
    } finally {
      RegCloseKey(key);
    }
  }

  int? _open(int hive, String path, {required bool view64}) {
    final Pointer<HKEY> handle = calloc<HKEY>();
    final Pointer<Utf16> pathPointer = path.toNativeUtf16();
    try {
      final int access = keyRead | (view64 ? wow64Key64 : wow64Key32);
      if (RegOpenKeyEx(hive, pathPointer, 0, access, handle) != ERROR_SUCCESS) {
        return null;
      }
      return handle.value;
    } finally {
      calloc.free(pathPointer);
      calloc.free(handle);
    }
  }
}
