import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

typedef _CreateMutexNative = Int32 Function(
  Pointer<Void> attributes,
  Int32 initialOwner,
  Pointer<Utf16> name,
);
typedef _CreateMutexDart = int Function(
  Pointer<Void> attributes,
  int initialOwner,
  Pointer<Utf16> name,
);

/// The named mutex that says "SysPulse is running".
///
/// The installer names this same mutex in its AppMutex setting, so Windows can
/// see a running SysPulse before it starts replacing files. Created for the
/// life of the process and never closed on purpose: the kernel releases it when
/// the process ends, which is exactly the signal Setup waits for.
class SingleInstanceMutex {
  const SingleInstanceMutex._(this.handle, this.alreadyExisted);

  /// Keep the name stable: it is written into installer/syspulse_setup.iss.
  static const String name = 'SysPulseSingleInstance';

  final int handle;

  /// True when another SysPulse already held it.
  final bool alreadyExisted;

  bool get isHeld => handle != 0;

  static final _CreateMutexDart _createMutex =
      DynamicLibrary.open('kernel32.dll')
          .lookupFunction<_CreateMutexNative, _CreateMutexDart>('CreateMutexW');

  static SingleInstanceMutex acquire([String mutexName = name]) {
    if (!Platform.isWindows) {
      return const SingleInstanceMutex._(0, false);
    }
    final Pointer<Utf16> namePtr = mutexName.toNativeUtf16();
    try {
      final int handle = _createMutex(nullptr, FALSE, namePtr);
      final int error = GetLastError();
      return SingleInstanceMutex._(
        handle,
        error == ERROR_ALREADY_EXISTS,
      );
    } finally {
      free(namePtr);
    }
  }
}
