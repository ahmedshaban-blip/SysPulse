import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum DashboardTab {
  processMonitor,
  ramOptimizer,
  diskCleaner,
  focusMode,
  soloMode,
  appBlocker,
  portMonitor,
  appsManager,
  servicesManager,
  windowsUpdate,
}

class OverlayState extends Equatable {
  const OverlayState({
    this.themeMode = ThemeMode.dark,
    this.activeTab = DashboardTab.processMonitor,
    this.floatingWidgetWindowId,
    this.trayPopupWindowId,
  });

  final ThemeMode themeMode;
  final DashboardTab activeTab;
  final int? floatingWidgetWindowId;
  final int? trayPopupWindowId;

  bool get isFloatingWidgetOpen => floatingWidgetWindowId != null;

  OverlayState copyWith({
    ThemeMode? themeMode,
    DashboardTab? activeTab,
    int? floatingWidgetWindowId,
    bool clearFloatingWidget = false,
    int? trayPopupWindowId,
    bool clearTrayPopup = false,
  }) {
    return OverlayState(
      themeMode: themeMode ?? this.themeMode,
      activeTab: activeTab ?? this.activeTab,
      floatingWidgetWindowId: clearFloatingWidget
          ? null
          : (floatingWidgetWindowId ?? this.floatingWidgetWindowId),
      trayPopupWindowId: clearTrayPopup
          ? null
          : (trayPopupWindowId ?? this.trayPopupWindowId),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        themeMode,
        activeTab,
        floatingWidgetWindowId,
        trayPopupWindowId,
      ];
}
