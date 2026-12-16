import 'dart:io';

import 'package:syspulse/core/windows/syspulse_icon_builder.dart';

/// Standalone build-time generator that writes the multi-resolution Quvlox
/// SysPulse `.ico` icon into both `assets/icons/app_icon.ico` and
/// `windows/runner/resources/app_icon.ico`.
Future<void> main() async {
  final icoBytes = SysPulseIconBuilder.buildMultiResIco();

  final targets = <String>[
    'assets/icons/app_icon.ico',
    'windows/runner/resources/app_icon.ico',
  ];

  for (final path in targets) {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(icoBytes, flush: true);
    stdout.writeln('Generated ${file.path} (${icoBytes.length} bytes)');
  }
}
