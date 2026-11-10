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

Assert-Equal $null $r.Arms 'a lane with the hook test off has no per-arm table'
Remove-Item -Recurse -Force $lane

# Hook A/B test: per-arm counts, incidents and the directional label.
$hk = New-TestLane
Set-Content (Join-Path $hk 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
    'daily_target: 5', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence, 'hook_test: on')
function Add-SentCompanies([string]$Lane, [string[]]$Uens) {
    Start-RegisterBatch $Lane
    foreach ($u in $Uens) {
        Add-Company $Lane @{ key = "UEN:$u"; uen = $u; name = "Co $u" }
        foreach ($s in 'qualified', 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $Lane "UEN:$u" $s -Actor agent }
    }
    Complete-RegisterBatch
}
Add-SentCompanies $hk @('T00TEST4A', 'T00TEST6A', 'T00TEST7A', 'T00TEST3A', 'T00TEST9A')
Set-ProspectStatus $hk 'UEN:T00TEST4A' 'replied' -Actor agent -Positive no
Set-ProspectStatus $hk 'UEN:T00TEST7A' 'replied' -Actor agent -Positive yes
Set-ProspectStatus $hk 'UEN:T00TEST6A' 'replied' -Actor agent -Positive yes
Add-HookIncident $hk 'UEN:T00TEST4A' whatsapp blocked
Add-HookIncident $hk 'UEN:T00TEST6A' email reported
Add-HookIncident $hk 'UEN:T00TEST7A' whatsapp reported
$r = & $show -LaneDir $hk -Deadline '2026-12-31'
Assert-Equal 2 $r.Arms['B'].Reached 'arm B reached counts the even-digit companies'
Assert-Equal 3 $r.Arms['A'].Reached 'arm A reached counts the odd-digit companies'
Assert-Equal 2 $r.Arms['B'].Replied 'arm B any reply includes the hostile one'
Assert-Equal 1 $r.Arms['B'].NotPositive 'a not-positive reply is counted in its arm'
Assert-Equal 1 $r.Arms['A'].Replied 'arm A any reply'
Assert-Equal 1 $r.Arms['B'].WhatsAppIncidents 'a WhatsApp incident counts for its arm'
Assert-Equal 1 $r.Arms['B'].EmailIncidents 'an email incident counts for its arm'
Assert-Equal 1 $r.Arms['A'].WhatsAppIncidents 'incidents split by arm'
$md = Get-Content (Join-Path $hk 'control-log.md') -Raw
Assert-True ($md -match 'Directional: no winner until both arms reach 700 companies \(A 3, B 2\)') 'below 700 per arm the read-out says directional'
Assert-True ($md -match '10-week mark: \d{4}-\d{2}-\d{2}') 'the 10-week mark is printed'
$big = New-TestLane
Copy-Item (Join-Path $hk 'lane.md') (Join-Path $big 'lane.md')
Add-SentCompanies $big @(1..700 | ForEach-Object { 'T{0:D7}A' -f (2 * $_) })
Add-SentCompanies $big @(1..700 | ForEach-Object { 'T{0:D7}B' -f (2 * $_ + 1) })
$r = & $show -LaneDir $big -Deadline '2026-12-31'
Assert-True ((Get-Content (Join-Path $big 'control-log.md') -Raw) -match 'Read-out point reached') 'with 700 reached in both arms the read-out point is reached'
Remove-Item -Recurse -Force $hk, $big
Complete-Test
