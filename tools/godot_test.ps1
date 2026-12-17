# Graph Escape test runner with a lock file: only one Godot test runs at a time
# across every Claude session on this PC. Usage: .claude/skills/godot-test/SKILL.md
#   tools/godot_test.ps1 -Test parse_all
#   tools/godot_test.ps1 -Test puzzle_difficulty
#   tools/godot_test.ps1 -Test single_adventure -UserArgs '--only=devices'
#   tools/godot_test.ps1 -Online adventure -Only w3
#   tools/godot_test.ps1 -Online puzzle
#   tools/godot_test.ps1 -Import        (re-import changed PNGs etc. before tests)
# Exit codes: 0 pass, 1 fail, 2 usage, 3 lock wait timed out, 124 test timed out.
param(
    [string]$Test = '',
    [string[]]$UserArgs = @(),
    [switch]$Window,
    [int]$Fps = 0,
    [ValidateSet('', 'adventure', 'puzzle')][string]$Online = '',
    [string]$Only = '',
    [switch]$Capture,
    [int]$TimeoutSec = 900,
    [int]$WaitSec = 1200,
    [switch]$Full,
    [switch]$Import
)
$ErrorActionPreference = 'Stop'
$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$godot = if ($env:GODOT_CONSOLE) { $env:GODOT_CONSOLE } else { (Join-Path $env:USERPROFILE 'Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe') }
$logDir = Join-Path $root '.godot\test-logs'
$lock = Join-Path $root '.godot\godot_test.lock'

if ($Import) { if ($Test -or $Online) { Write-Output 'USAGE: -Import runs alone'; exit 2 }; $Test = 'import' }
elseif (($Test -eq '') -eq ($Online -eq '')) { Write-Output 'USAGE: give exactly one of -Test <name> or -Online adventure|puzzle'; exit 2 }
if ($Only -and $Online -ne 'adventure') { Write-Output 'USAGE: -Only is for -Online adventure (w1 or w3)'; exit 2 }
if (!(Test-Path -LiteralPath $godot)) { Write-Output "Godot not found: $godot (set GODOT_CONSOLE)"; exit 2 }
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$scriptPath = ''
if ($Test -and !$Import) {
    foreach ($candidate in @($Test, "$Test.gd", "tests/$Test", "tests/$Test.gd", "tests/${Test}_validation.gd")) {
        if ($candidate -like '*.gd' -and (Test-Path -LiteralPath (Join-Path $root $candidate))) { $scriptPath = $candidate.Replace('\', '/'); break }
    }
    if (!$scriptPath) { Write-Output "Test script not found: $Test"; exit 2 }
}

# --- Lock: wait while another wrapper holds it or any console Godot is running.
function Get-Busy {
    if (Test-Path -LiteralPath $lock) {
        $info = (Get-Content -LiteralPath $lock -ErrorAction SilentlyContinue | Select-Object -First 1)
        $ownerPid = 0
        if ($info -match '^pid=(\d+)') { $ownerPid = [int]$Matches[1] }
        $age = (Get-Date) - (Get-Item -LiteralPath $lock).LastWriteTime
        if ($ownerPid -and (Get-Process -Id $ownerPid -ErrorAction SilentlyContinue) -and $age.TotalHours -lt 2) { return "lock held: $info" }
        Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue # Stale: owner gone or older than 2 h.
    }
    $running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot*console*' })
    if ($running.Count -gt 0) { return "console Godot running: pid $(($running | ForEach-Object { $_.Id }) -join ',')" }
    return ''
}
$deadline = (Get-Date).AddSeconds($WaitSec)
$announced = $false
while ($true) {
    $busy = Get-Busy
    if (!$busy) {
        try {
            $stream = [IO.File]::Open($lock, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
            $bytes = [Text.Encoding]::UTF8.GetBytes("pid=$PID start=$(Get-Date -Format s) test=$Test$Online $Only $($UserArgs -join ' ')`n")
            $stream.Write($bytes, 0, $bytes.Length); $stream.Close()
            break
        } catch [IO.IOException] { $busy = 'lock just taken' }
    }
    if ((Get-Date) -gt $deadline) { Write-Output "LOCK TIMEOUT after $WaitSec s ($busy)"; exit 3 }
    if (!$announced) { Write-Output "WAITING: $busy"; $announced = $true }
    Start-Sleep -Seconds 2
}

$started = Get-Date
$stamp = $started.ToString('yyyyMMdd-HHmmss')
$code = 1
try {
    if ($Online) {
        $label = "qa-$Online-$stamp"
        $log = Join-Path $logDir "$label.log"
        $runnerArgs = @{ Label = $label; TestPort = $true }
        if (!$Capture) { $runnerArgs.Headless = $true } else { $runnerArgs.Capture = $true }
        if ($Only) { $runnerArgs.Only = $Only }
        try {
            # Out-File utf8: Tee-Object in PowerShell 5.1 writes UTF-16, which grep cannot read.
            & (Join-Path $root "tests\run_online_$Online.ps1") @runnerArgs *>&1 | Out-File -FilePath $log -Encoding utf8
            $code = if ($LASTEXITCODE) { $LASTEXITCODE } else { 0 }
        } catch { "RUNNER ERROR: $_" | Add-Content -LiteralPath $log -Encoding utf8; $code = 1 }
        $logs = @($log, (Join-Path $root ".godot\adventure\$label-host.out"), (Join-Path $root ".godot\adventure\$label-client.out"))
    } else {
        $name = if ($Import) { 'import' } else { [IO.Path]::GetFileNameWithoutExtension($scriptPath) }
        $out = Join-Path $logDir "$name-$stamp.out"
        $err = Join-Path $logDir "$name-$stamp.err"
        $godotArgs = @('--path', "`"$root`"")
        if (!$Window) { $godotArgs += '--headless' }
        if ($Fps -gt 0) { $godotArgs += @('--fixed-fps', "$Fps") }
        if ($Import) { $godotArgs += '--import' } else { $godotArgs += @('-s', "res://$scriptPath") }
        if ($UserArgs.Count -gt 0) { $godotArgs += '--'; $godotArgs += $UserArgs }
        $process = Start-Process -FilePath $godot -ArgumentList $godotArgs -NoNewWindow -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
        $null = $process.Handle # Cache the handle so ExitCode is available (PowerShell 5.1).
        if ($process.WaitForExit($TimeoutSec * 1000)) {
            $process.WaitForExit()
            $code = $process.ExitCode
        } else {
            Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
            $code = 124
        }
        $logs = @($out, $err)
    }
} finally {
    Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue
}

$seconds = [int]((Get-Date) - $started).TotalSeconds
$result = switch ($code) { 0 { 'PASS' } 124 { 'TIMEOUT' } default { 'FAIL' } }
Write-Output "RESULT $result (exit $code, ${seconds}s) $Test$Online $Only $($UserArgs -join ' ')"
Write-Output "LOGS $($logs -join ' | ')"
$existing = @($logs | Where-Object { Test-Path -LiteralPath $_ })
if ($Full) {
    Get-Content -LiteralPath $existing
} else {
    $pattern = 'FAIL|SCRIPT ERROR|Parse Error|ERROR:|PASSED|VALIDATION|TIMEOUT|EXIT \d+|RUNNER ERROR'
    $lines = @(Select-String -LiteralPath $existing -Pattern $pattern | ForEach-Object { $_.Line })
    $lines | Select-Object -First 60
    if ($lines.Count -gt 60) { Write-Output "... $($lines.Count - 60) more matching lines (use -Full or read the logs)" }
}
exit $code
