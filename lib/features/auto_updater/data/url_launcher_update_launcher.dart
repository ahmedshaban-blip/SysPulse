import 'dart:io';

import 'package:url_launcher/url_launcher.dart';

import '../domain/repositories/update_launcher.dart';

/// Opens the release page in the default browser.
class UrlLauncherUpdateLauncher implements UpdateLauncher {
  const UrlLauncherUpdateLauncher();

  @override
  Future<bool> runInstaller(String path) async {
    if (!File(path).existsSync()) return false;
    try {
      await Process.start(path, const <String>[], mode: ProcessStartMode.detached);
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> open(String url) async {
    final Uri? target = Uri.tryParse(url);
    if (target == null || !target.hasScheme) return false;
    try {
      return await launchUrl(target, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
