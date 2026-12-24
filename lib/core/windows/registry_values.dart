import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

typedef _RegEnumValueWNative = Int32 Function(
  IntPtr hKey,
  Uint32 dwIndex,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpcchValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

typedef _RegEnumValueWDart = int Function(
  int hKey,
  int dwIndex,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpcchValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

typedef _RegQueryValueExWNative = Int32 Function(
  IntPtr hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

typedef _RegQueryValueExWDart = int Function(
  int hKey,
  Pointer<Utf16> lpValueName,
  Pointer<Uint32> lpReserved,
  Pointer<Uint32> lpType,
  Pointer<Uint8> lpData,
  Pointer<Uint32> lpcbData,
);

/// Reads every value under an already opened registry key.
///
/// Strings come back as String, REG_DWORD as int, everything else is skipped
/// rather than guessed at.
class RegistryValues {
  RegistryValues() {
    final DynamicLibrary advapi32 = DynamicLibrary.open('advapi32.dll');
    _enumValue =
        advapi32.lookupFunction<_RegEnumValueWNative, _RegEnumValueWDart>(
      'RegEnumValueW',
    );
    _queryValue =
        advapi32.lookupFunction<_RegQueryValueExWNative, _RegQueryValueExWDart>(
      'RegQueryValueExW',
    );
  }

  static const int _regSz = 1;
  static const int _regExpandSz = 2;
  static const int _regDword = 4;

  late final _RegEnumValueWDart _enumValue;
  late final _RegQueryValueExWDart _queryValue;

  Map<String, Object> read(int key) {
    final Map<String, Object> result = <String, Object>{};
    final Pointer<Uint32> type = calloc<Uint32>();
    final Pointer<Uint32> size = calloc<Uint32>();
    try {
      for (final String name in _names(key)) {
        final Pointer<Utf16> namePointer = name.toNativeUtf16();
        try {
          size.value = 0;
          if (_queryValue(key, namePointer, nullptr, type, nullptr, size) !=
              ERROR_SUCCESS) {
            continue;
          }
          final Pointer<Uint8> data =
              calloc<Uint8>((size.value == 0 ? 2 : size.value) + 2);
          try {
            if (_queryValue(key, namePointer, nullptr, type, data, size) !=
                ERROR_SUCCESS) {
              continue;
            }
            switch (type.value) {
              case _regSz:
              case _regExpandSz:
                result[name] = data.cast<Utf16>().toDartString();
              case _regDword:
                result[name] = data.cast<Uint32>().value;
            }
          } finally {
            calloc.free(data);
          }
        } finally {
          calloc.free(namePointer);
        }
      }
      return result;
    } finally {
      calloc.free(type);
      calloc.free(size);
    }
  }

  List<String> _names(int key) {
    final List<String> names = <String>[];
    final Pointer<Utf16> buffer = wsalloc(512);
    final Pointer<Uint32> length = calloc<Uint32>();
    try {
      for (var index = 0; index < 512; index++) {
        length.value = 512;
        final int result = _enumValue(
            key, index, buffer, length, nullptr, nullptr, nullptr, nullptr);
        if (result != ERROR_SUCCESS) break;
        names.add(buffer.toDartString());
      }
      return names;
    } finally {
      calloc.free(buffer);
      calloc.free(length);
    }
  }
}
