; SysPulse — Quvlox Core Telemetry (@quvlox_studio)
; Inno Setup 6 Installer Script for Windows (x64)

#ifndef MyAppVersion
  #define MyAppVersion "1.0.1"
#endif

#ifndef ReleaseDir
  #define ReleaseDir "..\build\windows\x64\runner\Release"
#endif

#ifndef OutputDir
  #define OutputDir "..\dist"
#endif

#define MyAppName "SysPulse"
#define MyAppPublisher "Quvlox Studio (@quvlox_studio)"
#define MyAppURL "https://github.com/ahmedshaban-blip/SysPulse"
#define MyAppExeName "syspulse.exe"
#define MyAppIconName "syspulse_quvlox.ico"

[Setup]
AppId={{8E3C7D92-4B51-4F90-9A1D-71C4B8E902F4}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} v{#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
; Force Windows Explorer to flush its Shell Icon Cache immediately on install
ChangesAssociations=yes
; Allow standard user per-user install by default, or UAC elevation prompt if chosen
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#OutputDir}
OutputBaseFilename=SysPulse-Setup-v{#MyAppVersion}-win64
SetupIconFile=..\assets\icons\app_icon.ico
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#MyAppIconName}
; The app holds this mutex for its whole life (lib/core/windows/single_instance_mutex.dart),
; so Setup can see a running SysPulse instead of discovering it halfway through a copy.
AppMutex=SysPulseSingleInstance
; Let Setup ask a running SysPulse to close through Restart Manager...
CloseApplications=yes
; ...but never wait on it: [Code] below stops the app with a grace period.
CloseApplicationsFilter=*.exe
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: checkedonce
Name: "autostart"; Description: "Start SysPulse with Windows (floating widget on screen, dashboard closed)"; GroupDescription: "System Integration:"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\icons\app_icon.ico"; DestDir: "{app}"; DestName: "{#MyAppIconName}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppIconName}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppIconName}"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "SysPulse"; ValueData: """{app}\{#MyAppExeName}"" --startup"; Flags: uninsdeletevalue; Tasks: autostart

[Run]
Filename: "{sys}\ie4uinit.exe"; Parameters: "-show"; Flags: runhidden nowait skipifdoesntexist
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[Code]
const
  { How long the app gets to close itself before Setup ends it. }
  GraceMilliseconds = 2000;
  { Passed to SysPulse.exe: the app sends WM_CLOSE to the running instance. }
  QuitArgument = '--quit';

function PowerShellPath(): String;
begin
  Result := ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe');
end;

{ Runs one PowerShell command line hidden and returns its exit code, or -1 when
  PowerShell could not be started at all. }
function RunPowerShell(const Script: String): Integer;
var
  ResultCode: Integer;
begin
  Result := -1;
  if not Exec(PowerShellPath(),
    '-NoProfile -NonInteractive -WindowStyle Hidden -Command "' + Script + '"',
    '', SW_HIDE, ewWaitUntilTerminated, ResultCode) then
    Exit;
  Result := ResultCode;
end;

function IsSysPulseRunning(): Boolean;
begin
  { The script exits 1 only when a syspulse process exists. }
  Result := RunPowerShell(
    'if (Get-Process -Name syspulse -ErrorAction SilentlyContinue) { exit 1 }') = 1;
end;

function SysPulseExePath(): String;
var
  Candidate: String;
begin
  Result := '';
  Candidate := ExpandConstant('{app}\syspulse.exe');
  if FileExists(Candidate) then
  begin
    Result := Candidate;
    Exit;
  end;
  { A per-user install from an earlier version may sit under LocalAppData. }
  Candidate := ExpandConstant('{localappdata}\Programs\SysPulse\syspulse.exe');
  if FileExists(Candidate) then
  begin
    Result := Candidate;
    Exit;
  end;
  Candidate := ExpandConstant('{autopf}\SysPulse\syspulse.exe');
  if FileExists(Candidate) then
    Result := Candidate;
end;

{ Asks the running app to quit, waits the grace period, and only then ends it.
  Returns True when nothing of SysPulse is running any more. }
function StopRunningSysPulse(): Boolean;
var
  ExePath: String;
  ResultCode: Integer;
begin
  if not IsSysPulseRunning() then
  begin
    Result := True;
    Exit;
  end;

  { 1. Ask. The app handles --quit by closing itself through its normal
        shutdown, which also resumes any apps it had frozen. }
  ExePath := SysPulseExePath();
  if ExePath <> '' then
    Exec(ExePath, QuitArgument, '', SW_HIDE, ewNoWait, ResultCode);

  { 2. Wait. Two seconds, then look again. }
  Sleep(GraceMilliseconds);
  if not IsSysPulseRunning() then
  begin
    Result := True;
    Exit;
  end;

  { 3. End it. Setup cannot replace a running exe, and waiting forever is what
        made the last installer hang on "Closing applications...". }
  RunPowerShell(
    'Stop-Process -Name syspulse -Force -ErrorAction SilentlyContinue');
  Sleep(500);
  Result := not IsSysPulseRunning();
end;

function InitializeSetup(): Boolean;
begin
  { Before Setup touches a single file. }
  StopRunningSysPulse();
  Result := True;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  { In case the app was started again while the wizard was open. }
  StopRunningSysPulse();
  Result := '';
end;
