import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:win32/win32.dart';

import 'launch_log.dart';

/// What a launch that cannot continue leaves behind: a reason on screen and the
/// path of the log that says where it stopped, instead of a process that
/// disappears without a trace.
class StartupRecovery {
  const StartupRecovery._();

  static String message(LaunchLog log, Object error) =>
      'SysPulse could not start.\n\n$error\n\n'
      'The launch log is here:\n${log.file?.path ?? '(no log file)'}';

  static Future<void> report(LaunchLog log, Object error) async {
    final String text = message(log, error);
    stderr.writeln(text);
    if (Platform.isWindows) {
      final Pointer<Utf16> body = text.toNativeUtf16();
      final Pointer<Utf16> caption = 'SysPulse'.toNativeUtf16();
      try {
        MessageBox(0, body, caption, MB_ICONERROR | MB_OK);
      } on Object {
        // The log is already written; a dialog that fails changes nothing.
      } finally {
        free(body);
        free(caption);
      }
    }
    exit(1);
  }
}
