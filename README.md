# SysPulse — Quvlox Core Telemetry (`@quvlox_studio`)

A production-grade Windows Desktop system utility built with **Flutter Desktop**, native **Win32/FFI** & PowerShell/Registry APIs, **Feature-Based Clean Architecture** (`flutter_bloc` + `get_it`), and **Quvlox Core Telemetry (Palette 01)** design tokens.

---

## Synchronized Multi-Surface Architecture
1. **Main Full Dashboard Window (`1240x800`):** Frameless custom title bar, live telemetry strip (`CPU %`, `RAM %`, `C: Free`), Hero System Health summary card, and 4 modular control views (*Process Monitor*, *App Blocker & Freeze*, *RAM & CPU Optimizer*, *C: Drive Cleaner*).
2. **System Tray Quick-Action Popup (`360x480`):** Borderless popup anchored near the Windows taskbar clock with live CPU/RAM gauges, top 4 heavy grouped apps with one-click `[Kill]`, `[Purge RAM Now]`, and auto-hide on focus blur.
3. **Always-on-Top Floating Screen Widget (`220x64` / `240x160`):** Draggable, semi-transparent overlay pill with live RAM/CPU micro-bars, one-click `[Boost/Clean RAM]` with freed-MB toast feedback, and double-click to restore the Main Dashboard.

---

## Project Structure
```text
lib/
├── main.dart
├── core/
│   ├── di/injection_container.dart
│   ├── ipc/multi_window_ipc_service.dart
│   ├── theme/
│   │   ├── app_theme.dart
│   │   └── quvlox_tokens.dart
│   └── windows/
│       ├── protected_system_whitelist.dart
│       ├── win32_app_blocker_service.dart
│       ├── win32_disk_cleaner_service.dart
│       ├── win32_privilege_service.dart
│       ├── win32_process_service.dart
│       └── win32_ram_service.dart
└── features/
    ├── dashboard/presentation/
    ├── process_manager/presentation/
    ├── app_blocker/presentation/
    ├── ram_optimizer/presentation/
    ├── disk_cleaner/presentation/
    └── overlay_widget/presentation/
windows/
└── runner/main.cpp
```

---

## Running Locally on Windows
1. Generate standard Windows CMake/runner boilerplate around the custom `windows/runner/main.cpp` (if cloning onto a fresh machine):
   ```bash
   flutter create --platforms=windows .
   ```
   *(Keep `windows/runner/main.cpp` intact for single-instance mutex and `desktop_multi_window` plugin registration.)*
2. Install dependencies and launch:
   ```bash
   flutter pub get
   flutter run -d windows
   ```
3. **Administrator Elevation (Optional):** Run as Administrator (or click **Elevate (UAC)** in the sidebar) to unlock `HKLM` Image File Execution Options (`IFEO`) kernel-level app blocking and `C:\Windows\Temp` / `Prefetch` cleanup.
