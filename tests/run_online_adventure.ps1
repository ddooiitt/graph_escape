param([string]$Label = 'native', [switch]$Headless, [switch]$Capture, [switch]$TestPort, [string]$Only = '')
$ErrorActionPreference = 'Stop'
$taskRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskLogs = [IO.Path]::GetFullPath((Join-Path $taskRoot '.godot/adventure'))
if ($taskLogs -ne (Join-Path $taskRoot '.godot\adventure')) { throw 'Unexpected artifact directory' }
New-Item -ItemType Directory -Path $taskLogs -Force | Out-Null
Get-ChildItem -LiteralPath $taskLogs -File | Where-Object { $_.Extension -eq '' } | Remove-Item -Force
$taskGodot = if ($env:GODOT_CONSOLE) { $env:GODOT_CONSOLE } else { Join-Path $env:USERPROFILE 'Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' }
$taskProcesses = @()
foreach ($taskRole in @('host','client')) {
    $taskArgs = @('--path',$taskRoot,'--resolution','1280x720','--log-file',"$taskLogs/$Label-$taskRole.engine.log",'--script','res://tests/online_adventure_validation.gd')
    if ($Headless) { $taskArgs += '--headless' }
    $taskArgs += @('--',"--$taskRole",'--play-trace','--physics-trace')
    if ($Capture -and !$Headless) { $taskArgs += '--capture' }
    if ($TestPort) { $taskArgs += '--test-port' }
    if ($Only) { $taskArgs += "--only=$Only" } # e.g. -Only w3: World 3 steps alone.
    $taskProcess = Start-Process -FilePath $taskGodot -ArgumentList $taskArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput "$taskLogs/$Label-$taskRole.out" -RedirectStandardError "$taskLogs/$Label-$taskRole.err"
    $null = $taskProcess.Handle # Cache the handle so ExitCode is available (PowerShell 5.1).
    $taskProcesses += $taskProcess
    if ($taskRole -eq 'host') { Start-Sleep -Milliseconds 700 }
}
$taskDeadline = [DateTime]::UtcNow.AddSeconds(600)
while (($taskProcesses | Where-Object { !$_.HasExited }) -and [DateTime]::UtcNow -lt $taskDeadline) { Start-Sleep -Milliseconds 250 }
$taskFailed = $false
foreach ($taskProcess in $taskProcesses) {
    if (!$taskProcess.HasExited) { Stop-Process -Id $taskProcess.Id; Write-Output "TIMEOUT $($taskProcess.Id)"; $taskFailed = $true }
    else { Write-Output "EXIT $($taskProcess.Id): $($taskProcess.ExitCode)"; if ($taskProcess.ExitCode -ne 0) { $taskFailed = $true } }
}
Get-Content "$taskLogs/$Label-host.err","$taskLogs/$Label-client.err"
Get-Content "$taskLogs/$Label-host.out","$taskLogs/$Label-client.out" | Select-String 'VALIDATION'
if ($taskFailed) { exit 1 }
