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
; Both tasks below must arrive ticked, on a first install and on an update
; alike. Setup's default is to reuse the task selection of the previous
; installation, which means a user who ever left a box clear keeps seeing it
; clear forever; this asks the wizard to start from the script's defaults every
; time. A user who does not want an item still clears it on that page.
UsePreviousTasks=no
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
; No "unchecked" and no "checkedonce": both boxes are ticked whenever the wizard
; opens, including over an existing installation. checkedonce would untick them
; exactly there, which is the case this is meant to fix.
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "autostart"; Description: "Start SysPulse with Windows (opens the way Settings says)"; GroupDescription: "System Integration:"

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\assets\icons\app_icon.ico"; DestDir: "{app}"; DestName: "{#MyAppIconName}"; Flags: ignoreversion

[Icons]
; The AppUserModelID is what lets Windows show a toast from an unpackaged app:
; it must match the id the updater hands flutter_local_notifications.
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppIconName}"; AppUserModelID: "Quvlox.SysPulse"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; IconFilename: "{app}\{#MyAppIconName}"; Tasks: desktopicon

[Registry]
; No Run key on purpose: SysPulse requires an administrator token, so a Run
; entry would sit behind a UAC prompt at every sign-in. [Code] creates a logon
; scheduled task with /RL HIGHEST instead, and deletes any old Run value.

[Run]
Filename: "{sys}\ie4uinit.exe"; Parameters: "-show"; Flags: runhidden nowait skipifdoesntexist
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: shellexec postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\schtasks.exe"; Parameters: "/Delete /TN SysPulse /F"; Flags: runhidden; RunOnceId: "RemoveSysPulseLogonTask"

[Code]
const
  { How long the app gets to close itself before Setup ends it. }
  GraceMilliseconds = 2000;
  { Passed to SysPulse.exe: the app sends WM_CLOSE to the running instance. }
  QuitArgument = '--quit';
  { The uninstall entry Setup itself writes, per user and for all users. }
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{8E3C7D92-4B51-4F90-9A1D-71C4B8E902F4}_is1';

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

{ Where the previous install went, straight from its uninstall entry. This is
  the only way to name the exe before the wizard exists: InitializeSetup runs
  before Setup knows the install directory, and asking for that constant there
  is a runtime error, not a value. }
function InstalledDirFromRegistry(): String;
var
  Location: String;
begin
  Result := '';
  Location := '';
  if RegQueryStringValue(HKCU, UninstallKey, 'InstallLocation', Location) then
  begin
    if Location <> '' then
    begin
      Result := Location;
      Exit;
    end;
  end;
  if RegQueryStringValue(HKLM, UninstallKey, 'InstallLocation', Location) then
  begin
    if Location <> '' then
    begin
      Result := Location;
      Exit;
    end;
  end;
end;

function SysPulseExePath(): String;
var
  Candidate: String;
begin
  Result := '';
  Candidate := InstalledDirFromRegistry();
  if Candidate <> '' then
  begin
    Candidate := AddBackslash(Candidate) + 'syspulse.exe';
    if FileExists(Candidate) then
    begin
      Result := Candidate;
      Exit;
    end;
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

{ The app's own manifest requires an administrator token, so an unelevated
  Setup cannot start it: CreateProcess fails with error 740. This script runs
  with that token: it asks the app to quit, waits, and only then ends it. }
function BuildStopScript(const ExePath: String): String;
var
  Ask: String;
begin
  Ask := '';
  if ExePath <> '' then
    Ask :=
      '$exe = ''' + ExePath + '''' + #13#10 +
      'if (Test-Path -LiteralPath $exe) {' +
      ' Start-Process -FilePath $exe -ArgumentList ''--quit''' +
      ' -WindowStyle Hidden -ErrorAction SilentlyContinue }' + #13#10;
  Result :=
    Ask +
    'Start-Sleep -Milliseconds ' + IntToStr(GraceMilliseconds) + #13#10 +
    '$running = Get-Process -Name syspulse -ErrorAction SilentlyContinue' + #13#10 +
    'if ($running) {' +
    ' $running | Stop-Process -Force -ErrorAction SilentlyContinue }' + #13#10 +
    'Start-Sleep -Milliseconds 600' + #13#10 +
    'if (Get-Process -Name syspulse -ErrorAction SilentlyContinue) { exit 1 }' +
    Chr(13) + Chr(10) + 'exit 0' + Chr(13) + Chr(10);
end;

{ Runs a PowerShell script file with the administrator token, which Windows
  asks for as one UAC prompt. True when it ran and the script exited 0. }
function RunElevatedScript(const ScriptPath: String): Boolean;
begin
  Result := RunPowerShell(
    'Start-Process -FilePath "' + PowerShellPath() + '" -Verb RunAs -Wait' +
    ' -ArgumentList ''-NoProfile -NonInteractive -ExecutionPolicy Bypass' +
    ' -File "' + ScriptPath + '''') = 0;
end;

{ Asks the running app to quit, waits the grace period, and only then ends it.
  Returns True when nothing of SysPulse is running any more. }
function StopRunningSysPulse(): Boolean;
var
  ExePath, ScriptPath: String;
  ResultCode: Integer;
begin
  if not IsSysPulseRunning() then
  begin
    Result := True;
    Exit;
  end;

  ExePath := SysPulseExePath();
  { 1. Ask. A build from before 1.5.1 runs unelevated, so --quit starts
        directly and the app closes itself through its normal shutdown, which
        also resumes any apps it had frozen. }
  if ExePath <> '' then
    Exec(ExePath, QuitArgument, '', SW_HIDE, ewNoWait, ResultCode);
  Sleep(GraceMilliseconds);
  if not IsSysPulseRunning() then
  begin
    Result := True;
    Exit;
  end;

  { 2. 1.5.1 and later hold an administrator token, so only an elevated helper
        can ask one to quit, and only it can end one that will not. A copy
        whose path is unknown is still ended by name. }
  ScriptPath := ExpandConstant('{tmp}\syspulse-stop.ps1');
  if not SaveStringToFile(ScriptPath, BuildStopScript(ExePath), False) then
  begin
    Result := False;
    Exit;
  end;
  RunElevatedScript(ScriptPath);
  Result := not IsSysPulseRunning();
end;

var
  { Set when the task Windows ends up with is not the one SysPulse needs, so
    Setup says so at the end instead of finishing quietly with a broken
    autostart. }
  AutostartFailed: Boolean;

{ Whether the task Windows has right now is the one SysPulse needs: registered,
  with the administrator token, and not skipped on battery power. Setup does not
  take anyone's word for it; it reads the task back. }
function TaskLooksRight(): Boolean;
var
  Code: Integer;
  Path: String;
  Content: AnsiString;
begin
  Result := False;
  Path := ExpandConstant('{tmp}\syspulse-task.xml');
  DeleteFile(Path);
  Exec(ExpandConstant('{sys}\cmd.exe'),
    '/c schtasks /query /tn SysPulse /xml > "' + Path + '"',
    '', SW_HIDE, ewWaitUntilTerminated, Code);
  if not FileExists(Path) then Exit;
  if not LoadStringFromFile(Path, Content) then Exit;
  Result := (Pos('<RunLevel>HighestAvailable</RunLevel>', Content) > 0) and
    (Pos('<DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>',
      Content) > 0);
end;

{ Start with Windows is a logon task with the highest run level, the same entry
  the app's own Settings switch writes. A Run key would wait behind a UAC
  prompt at every sign-in, because the app requires an administrator token.

  A per-user Setup runs unelevated, and Windows then refuses both the task that
  starts elevated and an app whose own manifest requires it. That is why the
  registration goes through the same elevation helper that stops a running
  SysPulse, and why the result is read back instead of assumed. }
procedure CreateLogonTask();
var
  ResultCode: Integer;
  ScriptPath: String;
  Script: String;
begin
  AutostartFailed := False;
  if TaskLooksRight() then
    Exit;

  if IsAdmin then
  begin
    if Exec(ExpandConstant('{app}\{#MyAppExeName}'), '--register-startup', '',
        SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0) then
      Exit;
  end;

  ScriptPath := ExpandConstant('{tmp}\syspulse-register.ps1');
  Script :=
    '$exe = ''' + ExpandConstant('{app}\{#MyAppExeName}') + '''' + #13#10 +
    'Start-Process -FilePath $exe -ArgumentList ''--register-startup''' +
    ' -Wait -WindowStyle Hidden' + #13#10 +
    'exit 0' + #13#10;
  if SaveStringToFile(ScriptPath, Script, False) then
    RunElevatedScript(ScriptPath);

  AutostartFailed := not TaskLooksRight();
end;

{ Older builds registered a Run key. It is dead weight now and would start an
  unelevated copy, so Setup removes it whatever the user picked. }
procedure RemoveLegacyRunValue();
begin
  RegDeleteValue(HKEY_CURRENT_USER,
    'Software\Microsoft\Windows\CurrentVersion\Run', 'SysPulse');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    RemoveLegacyRunValue();
    if WizardIsTaskSelected('autostart') then
    begin
      CreateLogonTask();
      if AutostartFailed then
        MsgBox('Windows would not accept the start-with-Windows task, so SysPulse'
          + ' will not start on its own yet.' + #13#10 + #13#10
          + 'Open SysPulse, then Settings > General: it shows exactly what'
          + ' Windows reports and a Register button that fixes it.',
          mbInformation, MB_OK);
    end;
  end;
end;

function InitializeUninstall(): Boolean;
begin
  { The uninstaller runs unelevated too, and the app it has to stop does not. }
  StopRunningSysPulse();
  Result := True;
end;

function InitializeSetup(): Boolean;
begin
  { Before Setup touches a single file. Nothing here may ask for the install
    directory: it does not exist yet at this point. }
  StopRunningSysPulse();
  Result := True;
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  Stopped: Boolean;
begin
  { In case the app was started again while the wizard was open. }
  Stopped := StopRunningSysPulse();
  if not Stopped then
  begin
    { Setup would otherwise fail on locked files with a message about the
      mutex, which says nothing about what to do. }
    Result := 'SysPulse is still running and did not close, so its files cannot ' +
      'be replaced. Close SysPulse from the tray (right click, Exit), then run ' +
      'this installer again.';
    Exit;
  end;
  Result := '';
end;
