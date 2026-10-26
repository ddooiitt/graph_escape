# T5-M8 thesis measurement (2026-10-27): line counts of game / test / tool scripts
# at a given commit (default HEAD), read from git (working tree not used).
# powershell -NoProfile -ExecutionPolicy Bypass -File tests/measure/m8_line_counts.ps1 [-Commit <hash>]
param([string]$Commit = "HEAD")

$groups = [ordered]@{
	"게임 스크립트 scripts/*.gd" = '^scripts/.*\.gd$'
	"검사 스크립트 tests/*.gd" = '^tests/.*\.gd$'
	"검사 실행기 tests/*.ps1" = '^tests/.*\.ps1$'
	"도구 tools/*.gd·py·ps1" = '^tools/.*\.(gd|py|ps1)$'
	"장면 scenes/*.tscn" = '^scenes/.*\.tscn$'
	"스테이지 stages/*.tscn·tres" = '^stages/.*\.(tscn|tres)$'
}
$files = git ls-tree -r --name-only $Commit
$hash = git rev-parse --short $Commit
Write-Output "M8 commit=$hash"
Write-Output "M8 | 묶음 | 파일 | 전체 줄 | 빈 줄 아닌 줄 | 주석 줄(#, ##)"
foreach ($name in $groups.Keys) {
	$picked = $files | Where-Object { $_ -match $groups[$name] }
	$total = 0; $code = 0; $comment = 0
	foreach ($path in $picked) {
		$lines = git show "${Commit}:$path"
		foreach ($line in $lines) {
			$total += 1
			$trim = $line.Trim()
			if ($trim.Length -gt 0) { $code += 1 }
			if ($trim.StartsWith("#")) { $comment += 1 }
		}
	}
	Write-Output ("M8 | {0} | {1} | {2} | {3} | {4}" -f $name, @($picked).Count, $total, $code, $comment)
}
