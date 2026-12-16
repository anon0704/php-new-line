# Tests for scripts/chain/Chain.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force

$fence = '```'
function New-ChainLane([int]$Target) {
    $lane = New-TestLane
    Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
        "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
        "daily_target: $Target", 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)
    $lane
}

# AE1: 3 at contacts-found and 2 at selected resume from the right stage.
$lane = New-ChainLane 8
foreach ($k in 'A', 'B', 'C', 'D', 'E', 'F') { Add-Company $lane @{ key = $k; name = "Co $k" }; Set-ProspectStatus $lane $k 'qualified' -Actor engine }
foreach ($k in 'A', 'B', 'C', 'D', 'E') { Set-ProspectStatus $lane $k 'selected' -Actor engine }
foreach ($k in 'A', 'B', 'C') { Set-ProspectStatus $lane $k 'contacts-found' -Actor chain }
foreach ($k in 'A', 'B', 'C', 'D', 'E') { New-Item -ItemType Directory -Force (Join-Path $lane "prospects/co-$($k.ToLower())") | Out-Null }
$batch = Get-ChainBatch $lane
Assert-Equal 5 @($batch.Prospects).Count 'batch lists all five part-way prospects'
Assert-Equal 'collateral-prep' (@($batch.Prospects | Where-Object key -EQ 'A')[0].NextStage) 'contacts-found continues at collateral-prep'
Assert-Equal 'contact-discovery' (@($batch.Prospects | Where-Object key -EQ 'E')[0].NextStage) 'selected continues at contact-discovery'
Assert-Equal 3 @($batch.Prospects | Where-Object NextStage -EQ 'collateral-prep').Count 'three skip contact discovery'
Assert-Equal 3 $batch.NewPicksNeeded 'new picks = daily target minus part-way'
Set-ProspectStatus $lane 'A' 'pack-ready' -Actor agent
$b2 = Get-ChainBatch $lane
Assert-Equal 'review' (@($b2.Prospects | Where-Object key -EQ 'A')[0].NextStage) 'pack-ready goes to review'
$lane2 = New-ChainLane 2
foreach ($k in 'A', 'B', 'C') { Add-Company $lane2 @{ key = $k; name = $k }; Set-ProspectStatus $lane2 $k 'qualified' -Actor engine; Set-ProspectStatus $lane2 $k 'selected' -Actor engine }
foreach ($k in 'a', 'b', 'c') { New-Item -ItemType Directory -Force (Join-Path $lane2 "prospects/$k") | Out-Null }
Assert-Equal 0 (Get-ChainBatch $lane2).NewPicksNeeded 'never negative'
Remove-Item -Recurse -Force (Join-Path $lane2 'prospects')
$err = try { Get-ChainBatch $lane2 | Out-Null; '' } catch { $_.Exception.Message }
Assert-True ($err -match 'No prospect folder' -and $err -match 'A' -and $err -match 'C') 'a part-way prospect with no folder throws, naming its key'

# AE2: rotation rows in call order, wrapping, stable on repeat.
$rot = New-TestLane
$rows = 'k1', 'k2', 'k3', 'k4', 'k5' | ForEach-Object { Get-RotationRow $rot $_ -Rows 4 }
Assert-Equal '1,2,3,4,1' ($rows -join ',') 'five keys get rows 1..4 then wrap to 1'
$logPath = Join-Path $rot 'rotation-log.csv'
$before = @(Import-Csv $logPath).Count
Assert-Equal 2 (Get-RotationRow $rot 'k2' -Rows 4) 'a repeat call returns the same row'
Assert-Equal $before @(Import-Csv $logPath).Count 'a repeat call appends nothing'
Assert-Equal 5 $before 'one log row per key'
Assert-Equal 'time,key,row' ((Get-Content $logPath -TotalCount 1) -replace '"', '') 'rotation log columns'
Assert-Throws { Get-RotationRow $rot 'k9' -Rows 0 } 'Rows 0 throws'

# Telemetry.
$tel = New-TestLane
Add-ChainTelemetry $tel -Run 'r1' -Key 'A' -Stage 'contact-discovery' -Minutes 3.5 -Tokens 1200 -Subskills 'deep-research' -Result 'ok'
Add-ChainTelemetry $tel -Run 'r1' -Key 'B' -Stage 'collateral-prep' -Minutes 9 -Tokens 0 -Subskills '' -Result 'ok'
$tp = Join-Path $tel 'reports\chain-telemetry.csv'
Assert-Equal 'run,time,key,stage,minutes,tokens,subskills,result' ((Get-Content $tp -TotalCount 1) -replace '"', '') 'telemetry header'
$t = @(Import-Csv $tp)
Assert-Equal 2 $t.Count 'one row per call'
Assert-Equal 'contact-discovery' $t[0].stage 'telemetry stage stored'
Assert-Equal '1200' $t[0].tokens 'telemetry tokens stored'

# Approvals.
$ap = New-TestLane
New-Item -ItemType Directory (Join-Path $ap 'prospects\x') | Out-Null
$item = Join-Path $ap 'prospects\x\email.md'
Set-Content $item -Value 'first draft'
Assert-Throws { Add-Approval $ap -ItemPath $item -Decision approved } 'an approval outside a chain run is refused'
Add-Approval $ap -ItemPath $item -Decision approved -Named -Note 'owner yes in outreach-send'
Set-Content (Join-Path $ap 'chain-run.active') 'ended 2026-11-18T16:55:00'
Assert-Throws { Add-Approval $ap -ItemPath $item -Decision approved } 'a marker marked ended does not allow an approval'
Start-ChainRun $ap test
Add-Approval $ap -ItemPath $item -Decision approved
Set-Content $item -Value 'edited draft'
Add-Approval $ap -ItemPath $item -Decision rejected -Note 'wrong tone'
$a = @(Import-Csv (Join-Path $ap 'approvals.csv'))
Assert-Equal 'time,item,version,decision,note' ((Get-Content (Join-Path $ap 'approvals.csv') -TotalCount 1) -replace '"', '') 'approvals columns'
Assert-Equal 3 $a.Count 'rows are only appended'
Assert-Equal 'prospects/x/email.md' $a[0].item 'item is relative to the lane'
Assert-True ($a[0].version -match '^email\.md@[0-9A-F]{12}$') 'version is file name plus 12-char hash'
Assert-True ($a[0].version -ne $a[2].version) 'version changes when content changes'
Assert-Equal 'wrong tone' $a[2].note 'note stored'
Assert-Throws { Add-Approval $ap -ItemPath $item -Decision maybe } 'unknown decision refused'

# AE2: the first 50 B- items need the owner to name them; a bare yes covers the 51st.
$hk = New-TestLane
Add-TestCompany $hk @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co'; hook_arm = 'B-' }
Add-TestCompany $hk @{ key = 'UEN:T00TEST7A'; uen = 'T00TEST7A'; name = 'Alpha Co'; hook_arm = 'A' }
foreach ($k in 'UEN:T00TEST4A', 'UEN:T00TEST7A') { foreach ($st in 'qualified', 'selected') { Set-ProspectStatus $hk $k $st -Actor engine } }
$bDir = Join-Path $hk "prospects/$(Get-ProspectSlug (Get-Company $hk 'UEN:T00TEST4A'))"
$aDir = Join-Path $hk "prospects/$(Get-ProspectSlug (Get-Company $hk 'UEN:T00TEST7A'))"
New-Item -ItemType Directory $bDir, $aDir | Out-Null
foreach ($n in 1..51) { Set-Content (Join-Path $bDir "m$n.md") "b$n" }
Set-Content (Join-Path $aDir 'email.md') 'a'
Start-ChainRun $hk test
Assert-Throws { Add-Approval $hk -ItemPath (Join-Path $bDir 'm1.md') -Decision approved } 'a bare yes cannot approve the first B- item'
foreach ($n in 1..49) { Add-Approval $hk -ItemPath (Join-Path $bDir "m$n.md") -Decision approved -Named }
Assert-Throws { Add-Approval $hk -ItemPath (Join-Path $bDir 'm50.md') -Decision approved } 'a bare yes cannot approve the 50th with 49 approved'
Add-Approval $hk -ItemPath (Join-Path $bDir 'm50.md') -Decision approved -Named
Add-Approval $hk -ItemPath (Join-Path $bDir 'm51.md') -Decision approved
Assert-Equal 51 @(Import-Csv (Join-Path $hk 'approvals.csv')).Count 'the 51st is covered by a bare yes'
Add-Approval $hk -ItemPath (Join-Path $aDir 'email.md') -Decision approved
Assert-Equal 52 @(Import-Csv (Join-Path $hk 'approvals.csv')).Count 'an A item is never refused'

# The gate follows the arm label only: A and B+ items take a bare yes, B- is refused; no lane switch is read.
$kd = New-TestLane
$labels = [ordered]@{ 'UEN:T00TEST4A' = 'A'; 'UEN:T00TEST5A' = 'B+'; 'UEN:T00TEST6A' = 'B-' }
$kdirs = @{}
foreach ($k in $labels.Keys) {
    Add-TestCompany $kd @{ key = $k; uen = $k.Substring(4); name = "Co $k"; hook_arm = $labels[$k] }
    $kdirs[$k] = Join-Path $kd "prospects/$(Get-ProspectSlug (Get-Company $kd $k))"
    New-Item -ItemType Directory $kdirs[$k] | Out-Null
    Set-Content (Join-Path $kdirs[$k] 'email.md') 'x'
}
Start-ChainRun $kd test
Add-Approval $kd -ItemPath (Join-Path $kdirs['UEN:T00TEST4A'] 'email.md') -Decision approved
Add-Approval $kd -ItemPath (Join-Path $kdirs['UEN:T00TEST5A'] 'email.md') -Decision approved
Assert-Equal 2 @(Import-Csv (Join-Path $kd 'approvals.csv')).Count 'a bare yes approves A and B+ items'
Assert-Throws { Add-Approval $kd -ItemPath (Join-Path $kdirs['UEN:T00TEST6A'] 'email.md') -Decision approved } 'a bare yes cannot approve a B- item'
Assert-Equal 0 (Get-GatedApproved $kd).Count 'A and B+ items do not count toward the 50'
Assert-True ((Get-GatedFolders $kd).Count -eq 1) 'only the B- folder is gated'

# A multi-message WhatsApp counts once toward the 50.
$wc = New-TestLane
Add-TestCompany $wc @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co'; hook_arm = 'B-' }
$wDir = Join-Path $wc "prospects/$(Get-ProspectSlug (Get-Company $wc 'UEN:T00TEST4A'))/outbox"
New-Item -ItemType Directory $wDir | Out-Null
foreach ($f in @(1..49 | ForEach-Object { "m$_.md" }) + 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt', 'email-2.txt') { Set-Content (Join-Path $wDir $f) $f }
Start-ChainRun $wc test
foreach ($f in @(1..48 | ForEach-Object { "m$_.md" }) + 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt') { Add-Approval $wc -ItemPath (Join-Path $wDir $f) -Decision approved -Named }
$c = Get-GatedApproved $wc
Assert-True ($c.Count -eq 49 -and $c.Limit -eq 50) "a 3-message WhatsApp counts once ($($c.Count) of $($c.Limit))"
Assert-Throws { Add-Approval $wc -ItemPath (Join-Path $wDir 'm49.md') -Decision approved } 'so a bare yes is still refused at 49'
Add-Approval $wc -ItemPath (Join-Path $wDir 'email-2.txt') -Decision approved -Named
Assert-Equal 50 (Get-GatedApproved $wc).Count 'Email 2 is its own item'

# B- prospects waiting on review do not reduce new picks; A and B+ ones do.
$np = New-ChainLane 4
foreach ($k in 'UEN:T00TEST1A', 'UEN:T00TEST2A', 'UEN:T00TEST3A') {
    Add-TestCompany $np @{ key = $k; uen = $k.Substring(4); name = "Co $k"; hook_arm = @{ 'UEN:T00TEST1A' = 'B-'; 'UEN:T00TEST2A' = 'A'; 'UEN:T00TEST3A' = 'B+' }[$k] }
    foreach ($st in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $np $k $st -Actor agent }
    New-Item -ItemType Directory -Force (Join-Path $np "prospects/$(Get-ProspectSlug (Get-Company $np $k))") | Out-Null
}
$nb = Get-ChainBatch $np
Assert-Equal 2 $nb.NewPicksNeeded 'a B- prospect at pack-ready does not reduce new picks'
Assert-Equal 3 @($nb.Prospects).Count 'it is still in the batch for review'

# A pack-ready prospect whose email and WhatsApp items are all approved and queued is settled, not part-way; anything less keeps it part-way.
$sp = New-ChainLane 4
Start-ChainRun $sp test
New-Item -ItemType Directory -Force (Join-Path $sp 'prospects') | Out-Null
$queueRows = @(); $waTo = '+65 9123 4567'
function New-SettledProspect([string]$K, [string[]]$Files, [string[]]$Queued, [string]$Arm = 'A', [switch]$All) {
    Add-TestCompany $sp @{ key = $K; uen = $K.Substring(4); name = "Co $K"; hook_arm = $Arm }
    foreach ($st in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $sp $K $st -Actor agent }
    $slug = Get-ProspectSlug (Get-Company $sp $K)
    New-Item -ItemType Directory -Force (Join-Path $sp "prospects/$slug/outbox") | Out-Null
    foreach ($f in $Files) {
        $p = Join-Path $sp "prospects/$slug/outbox/$f"
        Set-Content $p -Value "To: $(if ($f -like 'whatsapp*') { $script:waTo } else { 'a@example.invalid' })`n`nbody $f"
        if ($All -or $f -notlike 'linkedin*') { Add-Approval $sp -ItemPath $p -Decision approved -Named }
        if ($f -in $Queued) { $script:queueRows += [pscustomobject]@{ key = $K; folder = $slug; channel = ($f -replace '\..*$'); file = "outbox/$f"; due = ''; note = '' } }
    }
}
New-SettledProspect 'UEN:T00SET1A' @('email.txt', 'whatsapp.txt', 'linkedin-note-1.txt') @('email.txt', 'whatsapp.txt')
New-SettledProspect 'UEN:T00SET2A' @('email.txt', 'whatsapp.txt', 'linkedin-note-1.txt') @('email.txt')
New-SettledProspect 'UEN:T00SET3A' @('linkedin-note-1.txt') @()
New-SettledProspect 'UEN:T00SET4B' @('email.txt', 'whatsapp.txt') @('email.txt', 'whatsapp.txt') 'B-'
New-SettledProspect 'UEN:T00SET5A' @('linkedin-note-1.txt') @() -All
New-SettledProspect 'UEN:T00SET6A' @('linkedin-note-1.txt') @() -All; Set-Content (Join-Path (Split-Path (Get-ChildItem (Join-Path $sp 'prospects') -Recurse -Filter 'linkedin-note-1.txt' | Where-Object FullName -match 't00set6a').DirectoryName) 'portal-answers.md') 'answers'
$waTo = '+65 6293 0000'; New-SettledProspect 'UEN:T00SET7A' @('email.txt', 'whatsapp.txt') @('email.txt'); $waTo = '+65 9123 4567'
New-SettledProspect 'UEN:T00SET8A' @('email.txt', 'whatsapp2.txt') @('email.txt'); Add-Approval $sp -ItemPath (Get-ChildItem (Join-Path $sp 'prospects') -Recurse -Filter 'whatsapp2.txt').FullName -Decision rejected
New-SettledProspect 'UEN:T00SET9A' @('email.txt', 'whatsapp.txt') @('email.txt'); Add-Content (Get-ChildItem (Join-Path $sp 'prospects') -Recurse -Filter 'whatsapp.txt' | Where-Object FullName -like '*t00set9a*').FullName 'edited'
$queueRows | Export-Csv (Join-Path $sp 'send-queue.csv') -NoTypeInformation -Encoding utf8
$sb = Get-ChainBatch $sp
$keys = @($sb.Prospects | ForEach-Object key)
Assert-True ('UEN:T00SET1A' -notin $keys) 'a pack whose email and WhatsApp are approved and queued is not part-way'
Assert-True ('UEN:T00SET2A' -in $keys) 'a pack with one unqueued WhatsApp is part-way'
Assert-True ('UEN:T00SET3A' -in $keys) 'a pack with no email or WhatsApp items is part-way'
Assert-True ('UEN:T00SET5A' -notin $keys) 'an approved LinkedIn-only pack is not part-way'
Assert-True ('UEN:T00SET6A' -in $keys) 'unapproved portal answers keep a pack part-way'
Assert-True ('UEN:T00SET7A' -notin $keys) 'a WhatsApp to a landline, which no send can take, does not keep a pack part-way'
Assert-True ('UEN:T00SET8A' -notin $keys) 'a WhatsApp the run left unapproved does not keep a pack part-way'
Assert-True ('UEN:T00SET9A' -in $keys) 'a WhatsApp edited after its approval keeps a pack part-way'
Assert-True ('UEN:T00SET4B' -in $keys) 'a gated B- prospect keeps its handling'
Assert-Equal 0 $sb.NewPicksNeeded 'settled and B- gated packs take no place: 4 minus the 4 part-way'

# Get-ChainBatch -Batch: part-way prospects first, then new picks up to the batch size (the daily target is not used).
$lb = New-ChainLane 8
foreach ($k in 'A', 'B', 'C') { Add-Company $lb @{ key = $k; name = "Co $k" }; Set-ProspectStatus $lb $k 'qualified' -Actor engine; Set-ProspectStatus $lb $k 'selected' -Actor engine; New-Item -ItemType Directory -Force (Join-Path $lb "prospects/co-$($k.ToLower())") | Out-Null }
$bb = Get-ChainBatch $lb -Batch 10
Assert-Equal 3 @($bb.Prospects).Count 'with a batch size the part-way prospects are still listed'
Assert-Equal 7 $bb.NewPicksNeeded 'new picks = batch size minus part-way'
Assert-Equal 0 (Get-ChainBatch $lb -Batch 2).NewPicksNeeded 'a batch smaller than the part-way count needs no new picks'
Assert-Equal 2 @((Get-ChainBatch $lb -Batch 2).Prospects).Count 'and takes on only that many part-way prospects'
Assert-Equal 5 (Get-ChainBatch $lb).NewPicksNeeded 'without a batch size the daily target still applies'
$lg = New-ChainLane 8
foreach ($k in 'A', 'B', 'C', 'D') { Add-Company $lg @{ key = $k; name = "Co $k" }; Set-ProspectStatus $lg $k 'qualified' -Actor engine; Set-ProspectStatus $lg $k 'selected' -Actor engine; New-Item -ItemType Directory -Force (Join-Path $lg "prospects/co-$($k.ToLower())") | Out-Null }
Assert-Equal 2 @((Get-ChainBatch $lg -Batch 2).Prospects).Count 'a batch of 2 over 4 part-way prospects lists 2'

# The loop's decisions (Get-LoopAction), the next 07:00 (Get-NextWake) and the refused-item pings (Get-RefusedPings).
$ok = "chatter`nRun complete - bca-contractors, chain 2026-11-13-1700."
Assert-Equal 'run' (Get-LoopAction -DayTotal 44 -Cap 54).Action 'below the cap with the window open: run'
Assert-Equal 'rest' (Get-LoopAction -DayTotal 54 -Cap 54).Action 'at the cap: rest'
Assert-Equal 'rest' (Get-LoopAction -DayTotal 60 -Cap 54).Action 'above the cap: rest'
Assert-Equal 'run' (Get-LoopAction -DayTotal 149 -Cap 150).Action 'one short of the target: run, whatever the hour'
Assert-Equal 'run' (Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput $ok).Action 'a finished run does not stop the loop'
$stopA = Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput "working...`nSTOP: the M: drive is unavailable"
Assert-True ($stopA.Action -eq 'stop' -and $stopA.Reason -match 'M: drive is unavailable') 'a run without its closing line stops the loop and names its last line'
Assert-Equal 'stop' (Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput $ok -NoProgress 2).Action 'two batches in a row that added nothing stop the loop'
Assert-Equal 'run' (Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput $ok -NoProgress 1).Action 'one such batch does not'
Assert-Equal 'run' (Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput 'working...' -BadRuns 2).Action 'fewer than three unfinished runs in a row are retried'
$stopE = Get-LoopAction -DayTotal 40 -Cap 54 -LastOutput ''
Assert-True ($stopE.Action -eq 'stop' -and $stopE.Reason -match 'no output') 'a run with no output at all stops the loop'
$hp = Get-HeadlessPrompt 'bca-contractors' 1
Assert-True ($hp -match 'lane bca-contractors' -and $hp -match 'batch of 1 prospects' -and $hp -match 'closing line') 'the headless prompt names the lane, the batch and the closing line'
Assert-True ($hp -match "only runner" -and $hp -match 'chain-run.active' -and $hp -match 'do not stop') 'and says the run is the lane''s only runner, so the last run''s marker is not a reason to stop'
Assert-Equal '2026-11-14T07:00:00' (Get-NextWake ([datetime]'2026-11-13T15:00:00') 7).ToString('s') 'the next 07:00 after 15:00 is tomorrow'
Assert-Equal '2026-11-13T07:00:00' (Get-NextWake ([datetime]'2026-11-13T05:00:00') 7).ToString('s') 'the next 07:00 before 07:00 is today'
Assert-Equal '2026-11-14T07:00:00' (Get-NextWake ([datetime]'2026-11-13T07:00:00') 7).ToString('s') 'at 07:00 sharp it is tomorrow'
Assert-Equal '2026-12-01T07:00:00' (Get-NextWake ([datetime]'2026-11-30T23:30:00') 7).ToString('s') 'the next 07:00 crosses a month end'
$rf = @([pscustomobject]@{ Lane = 'a'; Key = 'K1'; Company = 'ACME'; Channel = 'email'; Reason = 'placeholder [Name]' })
$p1 = @(Get-RefusedPings $rf @())
Assert-True ($p1.Count -eq 1 -and $p1[0].Text -match 'ACME' -and $p1[0].Text -match 'email' -and $p1[0].Text -match 'placeholder \[Name\]') 'a new refused item gets one ping naming company, channel and reason'
Assert-Equal 0 @(Get-RefusedPings $rf @($p1[0].Id)).Count 'an item already pinged is not pinged again'

$cl = New-TestLane; $mk = Join-Path $cl 'chain-run.active'
Clear-ChainRun $cl
Assert-True (-not (Test-Path $mk)) 'clearing a lane with no marker is a no-op'
Set-Content $mk x; Clear-ChainRun $cl
Assert-True (-not (Test-Path $mk) -or (Get-Content $mk -Raw) -match '^ended') 'a run marker is gone or marked ended when the run ends'
Set-Content $mk x; $held = [IO.File]::Open($mk, 'Open', 'ReadWrite', 'None')
try { Assert-Throws { Clear-ChainRun $cl } 'a marker that cannot be written is reported, not ignored' } finally { $held.Dispose() }
# Smoke test of Start-ChainLoop.ps1 with a stub runner, ping, sleep and clock: no claude, no Telegram, no wait.
function Add-LoggedSends([string]$LaneDir, [int]$N) {
    $t = (Get-SgNow).ToString('s')
    1..$N | ForEach-Object { [pscustomobject][ordered]@{ time = $t; key = "S$_"; folder = ''; account = ''; recipient = ''; file = 'email.txt'; hash = ''; result = 'attempting'; error = '' } } | Export-Csv (Join-Path $LaneDir 'sends-email.csv') -NoTypeInformation -Encoding utf8
}
function New-LoopWorkspace { $ws = New-TestLane; New-Item -ItemType Directory -Force (Join-Path $ws 'lanes/a') | Out-Null; $ws }
function Invoke-LoopSmoke([scriptblock]$Runner, [int]$Max, [string]$Ws, [int]$Target = 150) {
    # $st is shared by reference: the stub blocks are closures over it, so what they record is visible here.
    $st = $script:st = @{ pings = [Collections.ArrayList]::new(); runs = 0; slept = [Collections.ArrayList]::new() }
    $env:WORKSPACE_DIR = $Ws
    $state = Join-Path ([IO.Path]::GetTempPath()) ("loop-" + [guid]::NewGuid().ToString('N'))
    & (Join-Path $PSScriptRoot '..\scripts\chain\Start-ChainLoop.ps1') -Lanes 'a' -QueueTarget $Target -StateDir $state -MaxLoops $Max -Clock { (Get-SgNow).Date.AddHours(10) } `
        -Ping { param($t) $st.pings.Add($t) | Out-Null }.GetNewClosure() -Sleep { param($u) $st.slept.Add($u) | Out-Null }.GetNewClosure() `
        -Runner ([scriptblock]::Create('param($l, $n) $st.runs++; $st.batch = $n; ' + $Runner.ToString())).GetNewClosure() | Out-Null
}
$savedWs = $env:WORKSPACE_DIR
Invoke-LoopSmoke { "Run complete - bca-contractors, chain x." } 6 (New-LoopWorkspace)
Assert-Equal 5 $st.runs 'a loop whose runs add nothing stops after five'
Assert-Equal 1 $st.batch 'each run takes one prospect, so it is queued and pinged before the next starts'
Assert-True ($st.pings[-1] -match 'Loop stopped' -and $st.pings[-1] -match 'added nothing') 'and pings why it stopped'
Invoke-LoopSmoke { 'working...' } 6 (New-LoopWorkspace)
Assert-True ($st.runs -eq 3 -and $st.pings[-1] -match 'closing line') 'three runs in a row without a closing line stop the loop'
Invoke-LoopSmoke { '' } 6 (New-LoopWorkspace)
Assert-True ($st.runs -eq 3 -and $st.pings[-1] -match 'no output') 'so do three that print nothing'
Invoke-LoopSmoke { "Run complete - bca-contractors, chain x." } 2 (New-LoopWorkspace) 0
Assert-Equal 0 $st.runs 'no run starts when the queue target is already met'
Assert-Equal (Get-NextWake ((Get-SgNow).Date.AddHours(10)) 7) $st.slept[0] 'the loop rests until the next 07:00'
Assert-True ($st.pings[0] -match 'Resting') 'and pings when it rests'
$wsS = New-LoopWorkspace
Invoke-LoopSmoke ([scriptblock]::Create("Add-LoggedSends '$(Join-Path $wsS 'lanes/a')' 1; 'Run complete - bca-contractors, chain x.'")) 3 $wsS
Assert-Equal 3 $st.runs 'batches whose queue drains into sends still count as progress'
$wsM = New-LoopWorkspace; $mk = Join-Path $wsM 'lanes/a/chain-run.active'
Invoke-LoopSmoke ([scriptblock]::Create("Set-Content '$mk' x; 'Run complete - bca-contractors, chain x.'")) 1 $wsM
Assert-True (-not (Test-Path $mk)) 'the run marker is cleared when its run ends, so the next run does not read it as a live runner'
$env:WORKSPACE_DIR = $savedWs

# A loop given 'a,b' as one string (pwsh -File) runs the lanes one at a time
$wsL = New-LoopWorkspace; $env:WORKSPACE_DIR = $wsL; $stateL = New-TestLane; $lanesRun = [Collections.ArrayList]::new()
& (Join-Path $PSScriptRoot '..\scripts\chain\Start-ChainLoop.ps1') -Lanes 'a,b' -StateDir $stateL -MaxLoops 2 -Ping { param($t) } -Sleep { param($u) } -Runner { param($l, $n) [void]$lanesRun.Add($l); 'Run complete - x.' } | Out-Null
Assert-Equal 'a|b' ($lanesRun -join '|') 'two lanes given as one string are two lanes'

# Each lane keeps its own -QueueTarget: a lane at its target takes no run while another is below it
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendQueue.psm1') -Force -DisableNameChecking
$wsT = New-LoopWorkspace; $la = Join-Path $wsT 'lanes/a'; $env:WORKSPACE_DIR = $wsT
Set-Content "$la/lane.md" 'reply_owner: Test Owner'; New-Item -ItemType Directory "$la/prospects/p1" -Force | Out-Null
Set-Content "$la/prospects/p1/email.txt" "To: p1@example.com`nSubject: Hi`n`nBody"
Add-TestCompany $la @{ key = 'K1'; name = 'EXAMPLE 1'; hook_arm = 'A' }
$it = [pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'email'; file = 'email.txt' }; Approve-TestItems $la @($it); Add-ToSendQueue $la @($it) | Out-Null
$lanesRun = [Collections.ArrayList]::new()
& (Join-Path $PSScriptRoot '..\scripts\chain\Start-ChainLoop.ps1') -Lanes 'a,b' -QueueTarget 1 -StateDir (New-TestLane) -MaxLoops 2 -Ping { param($t) } -Sleep { param($u) } -Runner { param($l, $n) [void]$lanesRun.Add($l); 'Run complete - x.' } | Out-Null
Assert-Equal 'b|b' ($lanesRun -join '|') 'a lane at its own queue target takes no run while another lane is below it'
$wsD = New-LoopWorkspace; $env:WORKSPACE_DIR = $wsD; $script:dk = 0; $lanesRun = [Collections.ArrayList]::new()
& (Join-Path $PSScriptRoot '..\scripts\chain\Start-ChainLoop.ps1') -Lanes 'a,b' -StateDir (New-TestLane) -MaxLoops 5 -Ping { param($t) } -Sleep { param($u) } -Runner { param($l, $n) [void]$lanesRun.Add($l); if ($l -eq 'a') { $script:dk++; Add-LoggedSends (Join-Path $wsD 'lanes/a') $script:dk }; 'Run complete - x.' } | Out-Null
Assert-Equal 'a|b|a|a|a' ($lanesRun -join '|') 'a lane whose run added nothing yields to one that adds'
$env:WORKSPACE_DIR = $savedWs

# The sender task's restart of a dead loop
$rs = New-TestLane; $rlog = Join-Path $rs 'loop-log.txt'; $restart = Join-Path $PSScriptRoot '..\scripts\chain\Restart-ChainLoop.ps1'
Set-Content $rlog '2026-11-13 10:00 | loop start: batch 1, lanes a,b', '2026-11-13 11:00 | stop: x'
Set-Content (Join-Path $rs 'loop.lock') ''
$started = [Collections.ArrayList]::new()
$go = { & $restart -StateDir $rs -Starter { param($l) [void]$started.Add($l) } | Out-Null }
& $go
Assert-Equal 0 $started.Count 'a loop log written just now is left alone'
$old = { (Get-Item $rlog).LastWriteTime = (Get-Date).AddHours(-1) }
& $old; $held = [IO.File]::Open((Join-Path $rs 'loop.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
try { & $go } finally { $held.Dispose() }
Assert-Equal 0 $started.Count 'a running loop, which holds loop.lock, is not started twice'
& $old; Set-Content (Join-Path $rs 'loop-off') x; & $go; Remove-Item (Join-Path $rs 'loop-off')
Assert-Equal 0 $started.Count 'a loop-off file keeps it off'
& $old; & $go
Assert-Equal 'a,b' ($started -join ';') 'a dead loop is started again with its lanes'
foreach ($n in 1..4) { & $old; & $go }
Assert-Equal 3 $started.Count 'at most three restarts a day'

Complete-Test
