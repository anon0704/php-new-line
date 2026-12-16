# Starts the refill loop again when it is not running: the Windows sender task calls this every run. A running loop holds
# loop.lock. The lanes come from the loop log's last start line. A loop-off file beside the log keeps it off; at most 3 restarts
# a day. Without a loop.lock no loop of this kind has run, so nothing is started. -Starter exists for tests.
param(
    [string]$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path,
    [string]$StateDir = (Join-Path $RepoRoot '.local\chain-run'),
    [int]$QuietMinutes = 20, [scriptblock]$Starter
)
if (-not $Starter) { $Starter = { param($lanes) Start-Process (Get-Process -Id $PID).Path -ArgumentList '-NoProfile', '-File', "`"$(Join-Path $PSScriptRoot 'Start-ChainLoop.ps1')`"", '-Lanes', $lanes, '-StateDir', "`"$StateDir`"", '-StallLimit', 15 -WorkingDirectory $RepoRoot -WindowStyle Hidden } }
$log = Join-Path $StateDir 'loop-log.txt'
if (-not (Test-Path -LiteralPath $log) -or -not (Test-Path -LiteralPath (Join-Path $StateDir 'loop.lock')) -or (Test-Path -LiteralPath (Join-Path $StateDir 'loop-off'))) { return }
if (((Get-Date) - (Get-Item -LiteralPath $log).LastWriteTime).TotalMinutes -lt $QuietMinutes) { return }
try { [IO.File]::Open((Join-Path $StateDir 'loop.lock'), 'Open', 'ReadWrite', 'None').Dispose() } catch [IO.IOException] { return }
$lines = Get-Content -LiteralPath $log
if (@($lines | Select-String "^$(Get-Date -Format yyyy-MM-dd) .*restarting the loop").Count -ge 3) { return }
$start = $lines | Select-String 'loop start: batch \d+, lanes (\S+)' | Select-Object -Last 1
if (-not $start) { return }
$lanes = $start.Matches[0].Groups[1].Value
Add-Content -LiteralPath $log ("{0:yyyy-MM-dd HH:mm} | restarting the loop: it was not running" -f (Get-Date))
& $Starter $lanes
"restarted the refill loop: $lanes"
