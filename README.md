# SysPulse — Quvlox Core Telemetry

A high-precision Windows Desktop system utility built with **Flutter Desktop**, native **Win32/FFI**, and **Quvlox Studio (`@quvlox_studio`)** design tokens.

## Core Capabilities
- **Grouped Process Monitor:** Aggregates multi-process apps (e.g., Brave, Chrome, Edge) with live combined RAM/CPU telemetry, background/tray detection (`MainWindowHandle == 0`), and one-click `Kill Process Tree`.
- **App Blocker & Freeze Mode:** Real-time background Watchdog isolate + Admin-optional Windows `IFEO` Registry Lock (`Image File Execution Options`), plus Startup (`HKCU/HKLM Run`) and Scheduled Task Guard.
- **RAM & CPU Optimizer:** Native `psapi.dll` (`EmptyWorkingSet`) memory trimming with live telemetry area charts and configurable auto-clean thresholds.
- **C: Drive Deep Cleaner:** Revo-style scanner for `%TEMP%`, `C:\Windows\Temp`, `Prefetch`, browser caches, Windows Update downloads, Recycle Bin, and orphaned `AppData`/`ProgramData` folders.
- **Synchronized Multi-Surface UI:**
  1. Main Full Dashboard Window
  2. System Tray Quick-Action Popup (`360x480`)
  3. Always-on-Top Floating Screen Widget (`220x64` / `240x160`)
