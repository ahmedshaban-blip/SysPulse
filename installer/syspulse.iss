; Inno Setup script for SysPulse.
; The workflow compiles this after `flutter build windows --release`:
;   ISCC.exe /DAppVersion=0.1.0 installer\syspulse.iss
; The installer is written to dist\SysPulse-<version>-setup.exe.
;
; Per-user install: no administrator prompt, everything lands under
; %LOCALAPPDATA%\Programs\SysPulse, and the Start Menu entry is per user.

#define AppName "SysPulse"
#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#define AppPublisher "Ahmed Shaban"
#define AppExeName "syspulse.exe"

[Setup]
AppId={{7C4E2A61-9D3B-4F18-8B2E-5A6F1C0D4E72}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=..\dist
OutputBaseFilename=SysPulse-{#AppVersion}-setup
SetupIconFile=..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
UninstallDisplayName={#AppName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
