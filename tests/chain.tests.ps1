# Tests for scripts/chain/Chain.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -Force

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
Start-ChainRun $ap test
Add-Approval $ap -ItemPath $item -Decision approved
Set-Content $item -Value 'edited draft'
Add-Approval $ap -ItemPath $item -Decision rejected -Note 'wrong tone'
$a = @(Import-Csv (Join-Path $ap 'approvals.csv'))
Assert-Equal 'time,item,version,decision,note' ((Get-Content (Join-Path $ap 'approvals.csv') -TotalCount 1) -replace '"', '') 'approvals columns'
Assert-Equal 2 $a.Count 'rows are only appended'
Assert-Equal 'prospects/x/email.md' $a[0].item 'item is relative to the lane'
Assert-True ($a[0].version -match '^email\.md@[0-9A-F]{12}$') 'version is file name plus 12-char hash'
Assert-True ($a[0].version -ne $a[1].version) 'version changes when content changes'
Assert-Equal 'wrong tone' $a[1].note 'note stored'
Assert-Throws { Add-Approval $ap -ItemPath $item -Decision maybe } 'unknown decision refused'

# AE2: the first 50 arm-B items need the owner to name them; a bare yes covers the 51st.
$hk = New-TestLane
Set-Content (Join-Path $hk 'lane.md') -Encoding utf8 -Value @('hook_test: on')
Add-Company $hk @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co' }
Add-Company $hk @{ key = 'UEN:T00TEST7A'; uen = 'T00TEST7A'; name = 'Alpha Co' }
foreach ($k in 'UEN:T00TEST4A', 'UEN:T00TEST7A') { foreach ($st in 'qualified', 'selected') { Set-ProspectStatus $hk $k $st -Actor engine } }
$bDir = Join-Path $hk "prospects/$(Get-ProspectSlug (Get-Company $hk 'UEN:T00TEST4A'))"
$aDir = Join-Path $hk "prospects/$(Get-ProspectSlug (Get-Company $hk 'UEN:T00TEST7A'))"
New-Item -ItemType Directory $bDir, $aDir | Out-Null
foreach ($n in 1..51) { Set-Content (Join-Path $bDir "m$n.md") "b$n" }
Set-Content (Join-Path $aDir 'email.md') 'a'
Start-ChainRun $hk test
Assert-Throws { Add-Approval $hk -ItemPath (Join-Path $bDir 'm1.md') -Decision approved } 'a bare yes cannot approve the first arm-B item'
foreach ($n in 1..49) { Add-Approval $hk -ItemPath (Join-Path $bDir "m$n.md") -Decision approved -Named }
Assert-Throws { Add-Approval $hk -ItemPath (Join-Path $bDir 'm50.md') -Decision approved } 'a bare yes cannot approve the 50th with 49 approved'
Add-Approval $hk -ItemPath (Join-Path $bDir 'm50.md') -Decision approved -Named
Add-Approval $hk -ItemPath (Join-Path $bDir 'm51.md') -Decision approved
Assert-Equal 51 @(Import-Csv (Join-Path $hk 'approvals.csv')).Count 'the 51st is covered by a bare yes'
Add-Approval $hk -ItemPath (Join-Path $aDir 'email.md') -Decision approved
Assert-Equal 52 @(Import-Csv (Join-Path $hk 'approvals.csv')).Count 'a control-arm item is never refused'
$hk2 = New-TestLane
Set-Content (Join-Path $hk2 'lane.md') -Encoding utf8 -Value @('hook_test: on')
Add-Company $hk2 @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co' }
foreach ($st in 'qualified', 'selected') { Set-ProspectStatus $hk2 'UEN:T00TEST4A' $st -Actor engine }
$b2 = Join-Path $hk2 "prospects/$(Get-ProspectSlug (Get-Company $hk2 'UEN:T00TEST4A'))"
New-Item -ItemType Directory $b2 | Out-Null
Set-Content (Join-Path $b2 'email.md') -Value 'x'
Add-Approval $hk2 -ItemPath (Join-Path $b2 'email.md') -Decision rejected
Assert-Equal 1 @(Import-Csv (Join-Path $hk2 'approvals.csv')).Count 'a rejection is never refused'

Complete-Test
