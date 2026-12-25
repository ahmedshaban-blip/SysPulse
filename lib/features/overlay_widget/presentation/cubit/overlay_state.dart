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
  settings,
}

class OverlayState extends Equatable {
  const OverlayState({
    this.themeMode = ThemeMode.dark,
    this.activeTab = DashboardTab.processMonitor,
    this.previousTab = DashboardTab.processMonitor,
    this.floatingWidgetWindowId,
    this.trayPopupWindowId,
  });

  final ThemeMode themeMode;
  final DashboardTab activeTab;

  /// The tab to come back to when Settings closes. Settings is a surface of the
  /// shell, so leaving it is a tab change, not a pop.
  final DashboardTab previousTab;
  final int? floatingWidgetWindowId;
  final int? trayPopupWindowId;

  bool get isFloatingWidgetOpen => floatingWidgetWindowId != null;

  OverlayState copyWith({
    ThemeMode? themeMode,
    DashboardTab? activeTab,
    DashboardTab? previousTab,
    int? floatingWidgetWindowId,
    bool clearFloatingWidget = false,
    int? trayPopupWindowId,
    bool clearTrayPopup = false,
  }) {
    return OverlayState(
      themeMode: themeMode ?? this.themeMode,
      activeTab: activeTab ?? this.activeTab,
      previousTab: previousTab ?? this.previousTab,
      floatingWidgetWindowId: clearFloatingWidget
          ? null
          : (floatingWidgetWindowId ?? this.floatingWidgetWindowId),
      trayPopupWindowId:
          clearTrayPopup ? null : (trayPopupWindowId ?? this.trayPopupWindowId),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        themeMode,
        activeTab,
        previousTab,
        floatingWidgetWindowId,
        trayPopupWindowId,
      ];
}
