# Answers what a real Windows machine actually does with System Protection and
# Checkpoint-Computer, printing raw output so the app's parser can be checked
# against reality instead of against our assumptions.
# Run by .github/workflows/restore-point-probe.yml.
# Write-Host is used for every log line so function return values stay clean.

param(
  # Off by default: on a real machine this script must not change anything
  # unless it is asked to. The CI workflow passes it because the runner is
  # disposable.
  [switch]$EnableProtection
)

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$root = if ($env:GITHUB_WORKSPACE) { $env:GITHUB_WORKSPACE } else { (Get-Location).Path }
$outDir = Join-Path $root 'probe-out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Head([string]$title) {
  Write-Host ''
  Write-Host "===== $title ====="
}

function Save-Points([string]$fileName, $points) {
  $path = Join-Path $outDir $fileName
  if ($null -eq $points -or @($points).Count -eq 0) {
    '[]' | Out-File $path -Encoding utf8
  } else {
    @($points) | ConvertTo-Json -Depth 5 | Out-File $path -Encoding utf8
  }
}

function Dump-Points([string]$label, [string]$fileName) {
  Head "Get-ComputerRestorePoint $label"
  $points = @()
  try {
    $points = @(Get-ComputerRestorePoint -ErrorAction Stop)
  } catch {
    Write-Host ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
  }
  Write-Host ('Count: ' + $points.Count)
  foreach ($p in $points) {
    Write-Host '--- point'
    Write-Host ($p | Format-List * | Out-String -Width 400)
    $type = if ($null -eq $p.CreationTime) { 'null' } else { $p.CreationTime.GetType().FullName }
    Write-Host ('CreationTime runtime type: ' + $type)
    Write-Host ('CreationTime as string: ' + [string]$p.CreationTime)
    $asIso = if ($p.CreationTime -is [datetime]) { $p.CreationTime.ToString('o') } else { [string]$p.CreationTime }
    Write-Host ('CreationTime ToString(o): ' + $asIso)
  }
  Save-Points $fileName $points
  return , $points
}

function Run-Checkpoint([string]$label) {
  Head $label
  $watch = [Diagnostics.Stopwatch]::StartNew()
  try {
    $result = Checkpoint-Computer -Description $label -RestorePointType MODIFY_SETTINGS -ErrorAction Stop
    Write-Host ('Output: ' + ($result | Out-String -Width 400))
    Write-Host 'Result: returned without an exception'
  } catch {
    Write-Host ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
  }
  $watch.Stop()
  Write-Host ('Elapsed seconds: ' + [math]::Round($watch.Elapsed.TotalSeconds, 2))
  Write-Host ('LASTEXITCODE: ' + $LASTEXITCODE)
}

Head 'Environment'
Write-Host ('OS: ' + [Environment]::OSVersion.VersionString)
Write-Host ('64-bit OS: ' + [Environment]::Is64BitOperatingSystem)
Write-Host ('Identity: ' + [Security.Principal.WindowsIdentity]::GetCurrent().Name)
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$elevated = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Write-Host ('Elevated: ' + $elevated)
Write-Host ('PowerShell: ' + $PSVersionTable.PSVersion.ToString())
$startedUtc = (Get-Date).ToUniversalTime()
Write-Host ('Probe start local: ' + (Get-Date).ToString('o'))
Write-Host ('Probe start UTC: ' + $startedUtc.ToString('o'))

Head 'System Protection: registry'
foreach ($key in @(
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore')) {
  Write-Host ('--- ' + $key)
  if (Test-Path $key) {
    Write-Host ((Get-ItemProperty $key | Out-String -Width 400))
  } else {
    Write-Host 'key not present'
  }
}

Head 'System Protection: services'
Write-Host ((Get-Service -Name VSS, swprv, SDRSVC -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String -Width 400))

Head 'System Protection: shadow storage'
try {
  Write-Host ((vssadmin list shadowstorage 2>&1 | Out-String -Width 400))
} catch {
  Write-Host ('EXCEPTION: ' + $_.Exception.Message)
}

Head 'System Protection: root/default SystemRestore'
try {
  Write-Host ((Get-CimInstance -Namespace root/default -ClassName SystemRestore -ErrorAction Stop | Format-List * | Out-String -Width 400))
} catch {
  Write-Host ('EXCEPTION: ' + $_.Exception.Message)
}

Head 'Enable-ComputerRestore on C:'
if (-not $EnableProtection) {
  Write-Host 'Skipped: pass -EnableProtection to try turning System Protection on.'
} else {
  try {
    Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop
    Write-Host 'Enable-ComputerRestore returned without an exception'
  } catch {
    Write-Host ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
  }
}

$before = Dump-Points 'BEFORE' 'points-before.json'

Run-Checkpoint 'SysPulse probe 1'
$after1 = Dump-Points 'AFTER 1' 'points-after1.json'

Run-Checkpoint 'SysPulse probe 2'
$after2 = Dump-Points 'AFTER 2' 'points-after2.json'

Head 'Verdict'
$beforeCount = @($before).Count
$after1Count = @($after1).Count
$after2Count = @($after2).Count
Write-Host ('Points before: ' + $beforeCount)
Write-Host ('Points after 1: ' + $after1Count)
Write-Host ('Points after 2: ' + $after2Count)

$threshold = $startedUtc.AddSeconds(-5)
$fresh1 = @(@($after1) | Where-Object { $_.CreationTime -is [datetime] -and $_.CreationTime.ToUniversalTime() -ge $threshold })
$fresh2 = @(@($after2) | Where-Object { $_.CreationTime -is [datetime] -and $_.CreationTime.ToUniversalTime() -ge $threshold })
Write-Host ('Points at or after start (-5s), after 1: ' + $fresh1.Count)
Write-Host ('Points at or after start (-5s), after 2: ' + $fresh2.Count)
$branch1 = if ($fresh1.Count -gt 0) { 'created' } else { 'notCreated' }
$branch2 = if ($fresh2.Count -gt $fresh1.Count) { 'created' } else { 'notCreated (throttle or no new point)' }
Write-Host ('First checkpoint branch: ' + $branch1)
Write-Host ('Second checkpoint branch: ' + $branch2)
Write-Host ('Elevated: ' + $elevated)
Write-Host ('Query raised: ' + $(if ($beforeCount -eq 0 -and $after1Count -eq 0) { 'no points at all, see exceptions above' } else { 'points were returned' }))
