import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/windows/window_chrome.dart';
import 'features/process_manager/process_cubit.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!acquireSingleInstance()) {
    // A second copy is already running. Exit quietly instead of opening a
    // second dashboard.
    exit(0);
  }
  WindowChrome.attach();
  runApp(
    BlocProvider<ProcessCubit>(
      create: (BuildContext context) => ProcessCubit()..start(),
      child: const SysPulseApp(),
    ),
  );
}

/// Session-local named mutex. win32 6.4 does not bind CreateMutexW, so this is
/// one small hand written binding instead of a runner patch in main.cpp.
const String _mutexName = r'Local\SysPulse.SingleInstance.v1';
const int _errorAlreadyExists = 183;

bool acquireSingleInstance() {
  try {
    final DynamicLibrary kernel32 = DynamicLibrary.open('kernel32.dll');
    final int Function(Pointer<Utf16>, int, Pointer<Utf16>) createMutex = kernel32.lookupFunction<
        IntPtr Function(Pointer<Utf16>, Int32, Pointer<Utf16>),
        int Function(Pointer<Utf16>, int, Pointer<Utf16>)>('CreateMutexW');
    final int Function() lastError =
        kernel32.lookupFunction<Uint32 Function(), int Function()>('GetLastError');

    final Pointer<Utf16> name = _mutexName.toNativeUtf16();
    try {
      final int handle = createMutex(nullptr, 0, name);
      if (handle == 0) return true; // Could not create: never block the user.
      return lastError() != _errorAlreadyExists;
    } finally {
      malloc.free(name);
    }
  } catch (_) {
    return true;
  }
}
