# SysPulse

A Windows process, memory and disk utility, built in Flutter. Phase 1 is the
grouped process manager: live CPU and RAM per application, kill process tree,
and a protected whitelist. No administrator rights are used anywhere in it.

Design surfaces live with the project owner: dashboard (dark and light), tray
popup 360x480, floating widget 220x64 and its expanded 240x160 state, all in the
Quvlox Core Telemetry palette.

## How this repository builds

The `windows/` runner is **not committed**. Every file here is edited through a
browser, and a generated runner is a few hundred files of C++ that nobody should
hand-maintain. The workflow does this instead:

```
flutter create --platforms=windows --project-name syspulse .
flutter pub get
flutter analyze --no-fatal-infos
flutter build windows --release
ISCC.exe /DAppVersion=<version> installer\syspulse.iss
```

Then it installs the result silently, checks that
`%LOCALAPPDATA%\Programs\SysPulse\syspulse.exe`, the Start Menu shortcut and the
uninstaller all exist, uninstalls it again, and only then uploads the artifacts:

* `syspulse-windows-installer` — `SysPulse-<version>-setup.exe`, per-user, no
  administrator prompt.
* `syspulse-windows-x64` — the bare Release folder, if you want to run it
  without installing.

## Build it locally

```
git clone https://github.com/ahmedshaban-blip/SysPulse
cd SysPulse
flutter create --platforms=windows --project-name syspulse .
flutter pub get
flutter run -d windows
```

Requires Flutter 3.50 or newer (Dart 3.14). `tray_manager` and `window_manager`
are not used in this phase; when phase 2 adds them, the floor stays at 3.50.

## Files

| path | what it is |
| --- | --- |
| `pubspec.yaml` | dependencies, pinned to versions that resolve on Flutter 3.50.3 |
| `analysis_options.yaml` | lints, with unused imports and locals as errors |
| `lib/main.dart` | entry point, single instance mutex, frameless window |
| `lib/app/app.dart` | shell: title bar, sidebar, status bar |
| `lib/app/theme/tokens.dart` | the palette. The only file with raw colours |
| `lib/app/theme/quvlox_theme.dart` | theme, type scale, path drawn glyphs |
| `lib/core/models/process_group.dart` | value types and number formatting |
| `lib/core/safety/protected_processes.dart` | the whitelist |
| `lib/core/windows/process_engine.dart` | enumeration, grouping, CPU deltas, kill |
| `lib/core/windows/window_chrome.dart` | dark caption, frameless style, drag, min/max/close |
| `lib/features/process_manager/process_cubit.dart` | 1 s sampling loop and filters |
| `lib/features/process_manager/process_page.dart` | dashboard: hero, table, rail |
| `installer/syspulse.iss` | Inno Setup script, per-user install |
| `.github/workflows/windows-release.yml` | the build, the install check, the uploads |

## Deliberately missing in phase 1

Tray icon, tray popup and the floating widget (phase 2). Freeze and block
(phase 3, watchdog only: the IFEO registry lock was cut because a bad
`Debugger` value makes an app impossible to launch and is awkward to undo). RAM
optimizer (phase 4). Disk cleaner (phase 5). Those rows are visible in the UI
tagged with their phase rather than pretending to work.
