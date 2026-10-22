# Tests for Show-ControlLog.ps1, on an invented lane.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $engine 'Register.psm1') -Force
$show = Join-Path $engine 'Show-ControlLog.ps1'

$lane = New-TestLane
$fence = '```'
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
    'daily_target: 5', 'meeting_target: 4', 'approved: 2026-10-23 test', 'sent_to_held_rate: 0.05', $fence)
foreach ($k in 'A', 'B', 'C', 'D') { Add-Company $lane @{ key = $k; name = $k }; Set-ProspectStatus $lane $k 'qualified' -Actor engine }

$r = & $show -LaneDir $lane -Deadline '2026-12-31' -Today '2026-10-22'
Assert-Equal 4 $r.Open 'open pool counts qualified companies'
Assert-Equal 'estimate (lane daily target)' $r.PaceNote 'no sends yet: pace is the lane estimate'
Assert-Equal 'estimate (lane.md)' $r.RateNote 'no meetings yet: rate is the lane estimate'
Assert-Equal 0.2 $r.Projected 'projection: 0.05 x min(4 open, 5 x 70 days)'

foreach ($s in 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $lane 'A' $s -Actor agent; Set-ProspectStatus $lane 'B' $s -Actor agent }
Set-ProspectStatus $lane 'A' 'replied' -Actor agent -Positive yes
Set-ProspectStatus $lane 'A' 'meeting-booked' -Actor agent
Set-ProspectStatus $lane 'A' 'meeting-held' -Actor agent
Set-ProspectStatus $lane 'B' 'replied' -Actor agent -Positive no
Set-ProspectStatus $lane 'B' 'closed' -Actor agent

$r = & $show -LaneDir $lane -Deadline '2026-12-31'
Assert-Equal 2 $r.Ever['sent'] 'sent counted from the log'
Assert-Equal 1 $r.Positive 'positive replies counted'
Assert-Equal 1 $r.Held 'held meetings counted'
Assert-Equal 2 $r.Open 'closed and sent companies leave the open pool'
Assert-Equal 'actual' $r.RateNote 'rate becomes actual once a meeting is held'
Assert-Equal 'actual' $r.PaceNote 'pace becomes actual once sends exist'
Assert-True (Test-Path (Join-Path $lane 'control-log.md')) 'control-log.md written'

Remove-Item -Recurse -Force $lane
Complete-Test
