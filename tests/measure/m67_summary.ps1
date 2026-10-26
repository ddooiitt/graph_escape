# T5-M6/M7 thesis measurement (2026-10-27): summarize the Client CSVs that
# tests/measure/m67_net.gd writes to .godot/measure/. Shake = frame-to-frame change
# of P1's drawn screen position measured from the Client's own body (P1 drawn - P2
# body on screen; the camera follows that body), so camera moves and zone-edge camera
# stops drop out.
# Counted frames: 30+ ticks after a turn (turn timing between the two processes
# differs by a few ticks). Headless frames are not paced like a real screen, so a
# frame may hold 0, 1 or 2 physics ticks; the tick columns show how often.
# M6b (window mode) files are m6w-*.
# powershell -NoProfile -ExecutionPolicy Bypass -File tests/measure/m67_summary.ps1 [-Filter 'm6*']
param([string]$Filter = 'm*')
$dir = Join-Path $PSScriptRoot '..\..\.godot\measure'
Write-Output "M67S | 조건 | 기록 시간 s | 센 프레임 | 평균 px | 95% px | 최대 px | 1px 넘는 프레임 | 프레임 간격 평균/최대 ms | 틱 0/1/2+개 든 프레임 | (거르기 전 평균 / 최대)"
foreach ($file in Get-ChildItem -LiteralPath $dir -Filter "$Filter-client.csv" | Sort-Object Name) {
	$rows = Import-Csv -LiteralPath $file.FullName
	$kept = New-Object System.Collections.Generic.List[double]
	$all = New-Object System.Collections.Generic.List[double]
	$gaps = New-Object System.Collections.Generic.List[double]
	$ticks = @(0, 0, 0)
	$prev = $null
	foreach ($row in $rows) {
		if ($prev) {
			$gaps.Add(([double]$row.frame_usec - [double]$prev.frame_usec) / 1000.0)
			$step = [int]$row.physics_tick - [int]$prev.physics_tick
			$ticks[[math]::Min(2, [math]::Max(0, $step))] += 1
		}
		if ($prev -and $row.leg -eq $prev.leg) {
			# Reference = my body as the camera follows it (its body, not its drawn
			# shape, which carries the prediction-correction ease); older CSVs without
			# that column fall back to the drawn shape.
			$refNow = if ($row.p2_body_screen_x) { [double]$row.p2_body_screen_x } else { [double]$row.p2_screen_x }
			$refPrev = if ($prev.p2_body_screen_x) { [double]$prev.p2_body_screen_x } else { [double]$prev.p2_screen_x }
			$shake = [math]::Abs(([double]$row.p1_screen_x - $refNow) - ([double]$prev.p1_screen_x - $refPrev))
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
	$seconds = ([double]$rows[-1].frame_usec - [double]$rows[0].frame_usec) / 1000000.0
	$gapStats = $gaps | Measure-Object -Average -Maximum
	Write-Output ("M67S | {0} | {1:N1} | {2} | {3:N3} | {4:N2} | {5:N2} | {6} | {7:N1}/{8:N1} | {9}/{10}/{11} | ({12:N3} / {13:N2})" -f $file.BaseName.Replace('-client', ''), $seconds, $sorted.Count, $mean, $p95, $max, $over, $gapStats.Average, $gapStats.Maximum, $ticks[0], $ticks[1], $ticks[2], $allMean, $allMax)
}
