# T5-M6/M7 thesis measurement (2026-10-27): summarize the Client CSVs that
# tests/measure/m67_net.gd writes to .godot/measure/. Shake = frame-to-frame change
# of P1's drawn screen position measured from the Client's own drawn body (P1 - P2
# on screen), so camera moves and zone-edge camera stops drop out.
# Counted frames: 30+ ticks after a turn (turn timing between the two processes
# differs by a few ticks). Headless frames are not paced like a real screen, so a
# frame may hold 0, 1 or 2 physics ticks; read the numbers with that in mind.
# powershell -NoProfile -ExecutionPolicy Bypass -File tests/measure/m67_summary.ps1
$dir = Join-Path $PSScriptRoot '..\..\.godot\measure'
Write-Output "M67S | 조건 | 센 프레임 | 평균 px | 95% px | 최대 px | 1px 넘는 프레임 | (거르기 전 평균 / 최대)"
foreach ($file in Get-ChildItem -LiteralPath $dir -Filter 'm*-client.csv' | Sort-Object Name) {
	$rows = Import-Csv -LiteralPath $file.FullName
	$kept = New-Object System.Collections.Generic.List[double]
	$all = New-Object System.Collections.Generic.List[double]
	$prev = $null
	foreach ($row in $rows) {
		if ($prev -and $row.leg -eq $prev.leg) {
			$shake = [math]::Abs(([double]$row.p1_screen_x - [double]$row.p2_screen_x) - ([double]$prev.p1_screen_x - [double]$prev.p2_screen_x))
			$all.Add($shake)
			if (([int]$row.physics_tick % 120) -ge 30) { $kept.Add($shake) }
		}
		$prev = $row
	}
	$sorted = $kept.ToArray(); [Array]::Sort($sorted)
	$mean = if ($sorted.Count) { ($sorted | Measure-Object -Average).Average } else { 0 }
	$p95 = if ($sorted.Count) { $sorted[[int][math]::Floor($sorted.Count * 0.95)] } else { 0 }
	$max = if ($sorted.Count) { $sorted[-1] } else { 0 }
	$over = @($sorted | Where-Object { $_ -gt 1.0 }).Count
	$allMean = ($all | Measure-Object -Average).Average
	$allMax = ($all | Measure-Object -Maximum).Maximum
	Write-Output ("M67S | {0} | {1} | {2:N3} | {3:N2} | {4:N2} | {5} | ({6:N3} / {7:N2})" -f $file.BaseName.Replace('-client', ''), $sorted.Count, $mean, $p95, $max, $over, $allMean, $allMax)
}
