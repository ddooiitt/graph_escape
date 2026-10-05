param([string]$Label = 'native', [switch]$Headless, [int]$Rtt = 0, [switch]$Jitter, [switch]$Reorder)
$ErrorActionPreference = 'Stop'
$taskRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$taskLogs = [IO.Path]::GetFullPath((Join-Path $taskRoot '.godot/mp9b'))
if ($taskLogs -ne (Join-Path $taskRoot '.godot\mp9b')) { throw 'Unexpected artifact directory' }
New-Item -ItemType Directory -Path $taskLogs -Force | Out-Null
Get-ChildItem -LiteralPath $taskLogs -File | Where-Object { $_.Extension -eq '' } | Remove-Item -Force
$taskGodot = 'C:\Users\USER\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$taskProcesses = @()
foreach ($taskRole in @('host','client')) {
    $taskArgs = @('--path',$taskRoot,'--resolution','1280x720','--log-file',"$taskLogs/$Label-$taskRole.engine.log",'--script','res://tests/online_respawn_camera_validation.gd')
    if ($Headless) { $taskArgs += '--headless' }
    $taskArgs += @('--',"--$taskRole",'--respawn-trace','--objective-trace',"--rtt=$Rtt")
    if (!$Headless) { $taskArgs += '--render' }
    if ($Jitter) { $taskArgs += '--jitter' }
    if ($Reorder) { $taskArgs += '--reorder' }
    $taskProcesses += Start-Process -FilePath $taskGodot -ArgumentList $taskArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput "$taskLogs/$Label-$taskRole.out" -RedirectStandardError "$taskLogs/$Label-$taskRole.err"
    if ($taskRole -eq 'host') { Start-Sleep -Milliseconds 700 }
}
$taskDeadline = [DateTime]::UtcNow.AddSeconds(60)
while (($taskProcesses | Where-Object { !$_.HasExited }) -and [DateTime]::UtcNow -lt $taskDeadline) { Start-Sleep -Milliseconds 250 }
$taskFailed = $false
foreach ($taskProcess in $taskProcesses) {
    if (!$taskProcess.HasExited) { Stop-Process -Id $taskProcess.Id; Write-Output "TIMEOUT $($taskProcess.Id)"; $taskFailed = $true }
    else { Write-Output "EXIT $($taskProcess.Id): $($taskProcess.ExitCode)"; if ($taskProcess.ExitCode -ne 0) { $taskFailed = $true } }
}
Get-Content "$taskLogs/$Label-host.err","$taskLogs/$Label-client.err"
Get-Content "$taskLogs/$Label-host.out","$taskLogs/$Label-client.out" | Select-String 'VALIDATION|PASS|CAMERA|RESPAWN_TRACE'
if ($taskFailed) { exit 1 }
