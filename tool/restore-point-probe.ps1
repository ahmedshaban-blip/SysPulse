# Answers what a real Windows machine actually does with System Protection and
# Checkpoint-Computer, printing raw output so the app's parser can be checked
# against reality instead of against our assumptions.
# Run by .github/workflows/restore-point-probe.yml (manual dispatch only).

$ErrorActionPreference = 'Continue'
$ProgressPreference = 'SilentlyContinue'

$outDir = Join-Path $env:GITHUB_WORKSPACE 'probe-out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Head([string]$title) {
  Write-Output ''
  Write-Output "===== $title ====="
}

function Dump-Points([string]$label, [string]$fileName) {
  Head "Get-ComputerRestorePoint $label"
  $points = @()
  try {
    $points = @(Get-ComputerRestorePoint -ErrorAction Stop)
  } catch {
    Write-Output ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
  }
  Write-Output ('Count: ' + $points.Count)
  foreach ($p in $points) {
    Write-Output '--- point'
    Write-Output ($p | Format-List * | Out-String -Width 400)
    $type = if ($null -eq $p.CreationTime) { 'null' } else { $p.CreationTime.GetType().FullName }
    Write-Output ('CreationTime runtime type: ' + $type)
    Write-Output ('CreationTime as string: ' + [string]$p.CreationTime)
    Write-Output ('CreationTime ToString(o): ' + $(if ($p.CreationTime -is [datetime]) { $p.CreationTime.ToString('o') } else { [string]$p.CreationTime }))
  }
  $points | ConvertTo-Json -Depth 5 | Out-File (Join-Path $outDir $fileName) -Encoding utf8
  return , $points
}

function Run-Checkpoint([string]$label) {
  Head $label
  $watch = [Diagnostics.Stopwatch]::StartNew()
  try {
    Checkpoint-Computer -Description $label -RestorePointType MODIFY_SETTINGS -ErrorAction Stop | Out-String -Width 400 | Write-Output
    Write-Output 'Result: returned without an exception'
  } catch {
    Write-Output ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
  }
  $watch.Stop()
  Write-Output ('Elapsed seconds: ' + [math]::Round($watch.Elapsed.TotalSeconds, 2))
  Write-Output ('LASTEXITCODE: ' + $LASTEXITCODE)
}

Head 'Environment'
Write-Output ('OS: ' + [Environment]::OSVersion.VersionString)
Write-Output ('64-bit OS: ' + [Environment]::Is64BitOperatingSystem)
Write-Output ('Identity: ' + [Security.Principal.WindowsIdentity]::GetCurrent().Name)
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
Write-Output ('Elevated: ' + $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
Write-Output ('PowerShell: ' + $PSVersionTable.PSVersion.ToString())
$startedLocal = Get-Date
$startedUtc = $startedLocal.ToUniversalTime()
Write-Output ('Probe start local: ' + $startedLocal.ToString('o'))
Write-Output ('Probe start UTC: ' + $startedUtc.ToString('o'))

Head 'System Protection: registry'
foreach ($key in @(
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore',
    'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore')) {
  Write-Output ('--- ' + $key)
  if (Test-Path $key) {
    Write-Output ((Get-ItemProperty $key | Out-String -Width 400))
  } else {
    Write-Output 'key not present'
  }
}

Head 'System Protection: services'
Write-Output ((Get-Service -Name VSS, swprv, SDRSVC -ErrorAction SilentlyContinue | Format-Table -AutoSize | Out-String -Width 400))

Head 'System Protection: shadow storage'
try {
  Write-Output ((vssadmin list shadowstorage 2>&1 | Out-String -Width 400))
} catch {
  Write-Output ('EXCEPTION: ' + $_.Exception.Message)
}

Head 'System Protection: root/default SystemRestore'
try {
  Write-Output ((Get-CimInstance -Namespace root/default -ClassName SystemRestore -ErrorAction Stop | Format-List * | Out-String -Width 400))
} catch {
  Write-Output ('EXCEPTION: ' + $_.Exception.Message)
}

Head 'Enable-ComputerRestore on C:'
try {
  Enable-ComputerRestore -Drive 'C:\' -ErrorAction Stop
  Write-Output 'Enable-ComputerRestore returned without an exception'
} catch {
  Write-Output ('EXCEPTION: ' + $_.Exception.GetType().FullName + ': ' + $_.Exception.Message)
}

$before = Dump-Points 'BEFORE' 'points-before.json'

Run-Checkpoint 'SysPulse probe 1'
$after1 = Dump-Points 'AFTER 1' 'points-after1.json'

Run-Checkpoint 'SysPulse probe 2'
$after2 = Dump-Points 'AFTER 2' 'points-after2.json'

Head 'Verdict'
Write-Output ('Points before: ' + $before.Count)
Write-Output ('Points after 1: ' + $after1.Count)
Write-Output ('Points after 2: ' + $after2.Count)

$threshold = $startedUtc.AddSeconds(-5)
$fresh1 = @($after1 | Where-Object { $_.CreationTime -is [datetime] -and $_.CreationTime.ToUniversalTime() -ge $threshold })
$fresh2 = @($after2 | Where-Object { $_.CreationTime -is [datetime] -and $_.CreationTime.ToUniversalTime() -ge $threshold })
Write-Output ('Points at or after start (-5s), after 1: ' + $fresh1.Count)
Write-Output ('Points at or after start (-5s), after 2: ' + $fresh2.Count)
Write-Output ('First checkpoint branch: ' + $(if ($fresh1.Count -gt 0) { 'created' } else { 'notCreated' }))
Write-Output ('Second checkpoint branch: ' + $(if ($fresh2.Count -gt $fresh1.Count) { 'created' } else { 'notCreated (throttle or no new point)' }))
Write-Output ('Elevated: ' + $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))
