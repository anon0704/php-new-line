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

Assert-Equal 'A,B+,B-' ($r.Arms.Keys -join ',') 'every lane has the per-arm table, with no lane switch'
Assert-Equal 0 $r.Arms['A'].Reached 'companies with no arm count in no arm'
Assert-True ($null -eq $r.Renewal) 'no inmail_allowance: no renewal figures'
Assert-True ((Get-Content (Join-Path $lane 'control-log.md') -Raw) -notmatch 'InMail credits') 'no inmail_allowance: no line'

# Renewal line: A and B were sent; A replied on LinkedIn and held a meeting; B replied elsewhere.
$today = (Get-Date).ToString('yyyy-MM-dd')
function Set-Window([string]$Window) {
    Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
        "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
        'daily_target: 5', 'meeting_target: 4', 'approved: 2026-10-23 test', 'sent_to_held_rate: 0.05',
        'inmail_allowance: 50', "subscription_window: $Window", $fence)
}
$sendRows = @(
    [pscustomobject]@{ time = "${today}T09:00:00"; key = 'A'; folder = 'a'; account = ''; recipient = 'u1'; file = 'a\outbox\linkedin-inmail-1.txt'; hash = ''; result = 'attempting'; error = '' }
    [pscustomobject]@{ time = "${today}T09:01:00"; key = 'A'; folder = 'a'; account = ''; recipient = 'u1'; file = 'a\outbox\linkedin-inmail-1.txt'; hash = ''; result = 'sent'; error = 'credits-left: 49' }
    [pscustomobject]@{ time = "${today}T09:02:00"; key = 'A'; folder = 'a'; account = ''; recipient = 'u2'; file = 'a\outbox\linkedin-open-2.txt'; hash = ''; result = 'sent'; error = '' }
    [pscustomobject]@{ time = "${today}T09:03:00"; key = 'B'; folder = 'b'; account = ''; recipient = 'u3'; file = 'b\outbox\linkedin-inmail-1.txt'; hash = ''; result = 'unknown'; error = '' }
    [pscustomobject]@{ time = '2020-01-05T09:00:00'; key = 'C'; folder = 'c'; account = ''; recipient = 'u4'; file = 'c\outbox\linkedin-inmail-1.txt'; hash = ''; result = 'sent'; error = '' }
)
$sendRows | Export-Csv (Join-Path $lane 'sends-linkedin.csv') -NoTypeInformation -Encoding utf8
foreach ($s in 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $lane 'D' $s -Actor agent }
Set-ProspectStatus $lane 'D' 'replied' -Actor agent -Reason linkedin
Set-Window "2026-01-01..2099-12-31"
$r = & $show -LaneDir $lane -Deadline '2026-12-31'
Assert-Equal 1 $r.Renewal.Credits 'credits: distinct inmail sends with latest result sent; open, unknown and out-of-window rows ignored'
Assert-Equal 50 $r.Renewal.Allowance 'allowance read from lane.md'
Assert-Equal 1 $r.Renewal.Replies 'LinkedIn replies counted; replies with another reason ignored'
Assert-Equal 1 $r.Renewal.Meetings 'meetings counted in the window'
Assert-True ((Get-Content (Join-Path $lane 'control-log.md') -Raw) -match 'InMail credits used: 1 of 50') 'control log carries the credits line'

Set-Window '2020-01-01..2020-01-31'
$r = & $show -LaneDir $lane -Deadline '2026-12-31'
Assert-Equal 1 $r.Renewal.Credits 'only the 2020 send is inside a 2020 window'
Assert-Equal 0 $r.Renewal.Replies 'replies outside the window ignored'
Assert-Equal 0 $r.Renewal.Meetings 'meetings outside the window ignored'

Set-ProspectStatus $lane 'D' 'sent' -Actor agent -Reason 'automatic reply'
Set-Window "2026-01-01..2099-12-31"
Assert-Equal 0 (& $show -LaneDir $lane -Deadline '2026-12-31').Renewal.Replies 'a reply undone as automatic no longer counts'
Set-ProspectStatus $lane 'D' 'replied' -Actor agent -Reason linkedin

Remove-Item -Recurse -Force $lane

# Hook arms: per-arm counts, incidents and the directional label, read from the register alone.
$hk = New-TestLane
Set-Content (Join-Path $hk 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
    'daily_target: 5', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)
function Add-SentCompanies([string]$Lane, [hashtable]$UenArms) {
    Start-RegisterBatch $Lane
    foreach ($u in $UenArms.Keys) {
        Add-Company $Lane @{ key = "UEN:$u"; uen = $u; name = "Co $u" }
        foreach ($s in 'qualified', 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $Lane "UEN:$u" $s -Actor agent }
    }
    Complete-RegisterBatch
    $arms = @{}; foreach ($u in $UenArms.Keys) { $arms["UEN:$u"] = $UenArms[$u] }; Set-TestHookArm $Lane $arms
}
Add-SentCompanies $hk @{ T00TEST4A = 'B-'; T00TEST6A = 'B-'; T00TEST7A = 'A'; T00TEST3A = 'A'; T00TEST9A = 'A'; T00TEST2A = 'B+' }
Set-ProspectStatus $hk 'UEN:T00TEST4A' 'replied' -Actor agent -Positive no
Set-ProspectStatus $hk 'UEN:T00TEST7A' 'replied' -Actor agent -Positive yes
Set-ProspectStatus $hk 'UEN:T00TEST6A' 'replied' -Actor agent -Positive yes
Add-HookIncident $hk 'UEN:T00TEST4A' whatsapp blocked
Add-HookIncident $hk 'UEN:T00TEST6A' email reported
Add-HookIncident $hk 'UEN:T00TEST7A' whatsapp reported
$r = & $show -LaneDir $hk -Deadline '2026-12-31'
Assert-Equal 2 $r.Arms['B-'].Reached 'B- reached counts its companies'
Assert-Equal 3 $r.Arms['A'].Reached 'A reached counts its companies'
Assert-Equal 1 $r.Arms['B+'].Reached 'B+ reached counts its company'
Assert-Equal 2 $r.Arms['B-'].Replied 'B- any reply includes the hostile one'
Assert-Equal 1 $r.Arms['B-'].NotPositive 'a not-positive reply is counted in its arm'
Assert-Equal 1 $r.Arms['A'].Replied 'A any reply'
Assert-Equal 1 $r.Arms['B-'].WhatsAppIncidents 'a WhatsApp incident counts for its arm'
Assert-Equal 1 $r.Arms['B-'].EmailIncidents 'an email incident counts for its arm'
Assert-Equal 1 $r.Arms['A'].WhatsAppIncidents 'incidents split by arm'
Assert-Equal 0 $r.Arms['B+'].WhatsAppIncidents 'B+ has none'
$md = Get-Content (Join-Path $hk 'control-log.md') -Raw
Assert-True ($md -match 'Directional: no winner until every arm reaches 800 companies \(A 3, B\+ 1, B- 2\)') 'below 800 per arm the read-out says directional'
$big = New-TestLane
Copy-Item (Join-Path $hk 'lane.md') (Join-Path $big 'lane.md')
$armsBig = @{}; foreach ($n in 1..800) { $armsBig['T{0:D7}A' -f $n] = 'A'; $armsBig['T{0:D7}P' -f $n] = 'B+'; $armsBig['T{0:D7}N' -f $n] = 'B-' }
Add-SentCompanies $big $armsBig
$r = & $show -LaneDir $big -Deadline '2026-12-31'
Assert-True ((Get-Content (Join-Path $big 'control-log.md') -Raw) -match 'Read-out point reached') 'with 800 reached in every arm the read-out point is reached'
Remove-Item -Recurse -Force $hk, $big
Complete-Test
