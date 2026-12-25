import 'dart:io';

import 'package:window_manager/window_manager.dart';

import '../domain/repositories/update_window_presenter.dart';

/// The real window, through window_manager. Off Windows it is a no-op, so a
/// test or a port to another platform never fails on a missing window.
class WindowManagerUpdatePresenter implements UpdateWindowPresenter {
  const WindowManagerUpdatePresenter();

  @override
  Future<void> reveal() async {
    if (!Platform.isWindows) return;
    if (!await windowManager.isVisible()) {
      await windowManager.show();
    }
    if (await windowManager.isMinimized()) {
      await windowManager.restore();
    }
    await windowManager.focus();
  }
}
