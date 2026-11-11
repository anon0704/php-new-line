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
Add-Company $hk @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co'; hook_arm = 'B' }
Add-Company $hk @{ key = 'UEN:T00TEST7A'; uen = 'T00TEST7A'; name = 'Alpha Co'; hook_arm = 'A' }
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

# Kind: a positive arm-B hook is treated like arm A; negative, missing and unknown Kind stay gated.
$kd = New-TestLane
Set-Content (Join-Path $kd 'lane.md') -Encoding utf8 -Value @('hook_test: on')
$kinds = @{ 'UEN:T00TEST4A' = 'Kind: positive'; 'UEN:T00TEST5A' = 'Kind: negative'; 'UEN:T00TEST6A' = ''; 'UEN:T00TEST8A' = 'Kind: maybe'; 'UEN:T00TEST9A' = 'Kind: positively unverified'; 'UEN:T00TESTBA' = 'Kind: positive-but-risky' }
$kdirs = @{}
foreach ($k in $kinds.Keys) {
    Add-Company $kd @{ key = $k; uen = $k.Substring(4); name = "Co $k"; hook_arm = 'B' }
    $kdirs[$k] = Join-Path $kd "prospects/$(Get-ProspectSlug (Get-Company $kd $k))"
    New-Item -ItemType Directory $kdirs[$k] | Out-Null
    Set-Content (Join-Path $kdirs[$k] 'email.md') 'x'
    Set-Content (Join-Path $kdirs[$k] 'selling-case.md') "## Hook (arm B)`nHook fact: Won an award. Source: https://example.com/x $($kinds[$k])"
}
Start-ChainRun $kd test
Add-Approval $kd -ItemPath (Join-Path $kdirs['UEN:T00TEST4A'] 'email.md') -Decision approved
Assert-Equal 1 @(Import-Csv (Join-Path $kd 'approvals.csv')).Count 'a bare yes approves a positive-kind arm-B item'
foreach ($k in 'UEN:T00TEST5A', 'UEN:T00TEST6A', 'UEN:T00TEST8A', 'UEN:T00TEST9A', 'UEN:T00TESTBA') {
    Assert-Throws { Add-Approval $kd -ItemPath (Join-Path $kdirs[$k] 'email.md') -Decision approved } "a bare yes cannot approve a $($kinds[$k] -replace '^$', 'missing-Kind') arm-B item"
}
Assert-Equal 0 (Get-ArmBApproved $kd).Count 'a positive-kind item does not count toward the 50'
Assert-True ((Get-ArmBFolders $kd).Count -eq 5) 'positive-kind folders are not gated'

# A multi-message WhatsApp counts once toward the 50.
$wc = New-TestLane
Set-Content (Join-Path $wc 'lane.md') -Encoding utf8 -Value @('hook_test: on')
Add-Company $wc @{ key = 'UEN:T00TEST4A'; uen = 'T00TEST4A'; name = 'Beta Co'; hook_arm = 'B' }
$wDir = Join-Path $wc "prospects/$(Get-ProspectSlug (Get-Company $wc 'UEN:T00TEST4A'))/outbox"
New-Item -ItemType Directory $wDir | Out-Null
foreach ($f in @(1..49 | ForEach-Object { "m$_.md" }) + 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt', 'email-2.txt') { Set-Content (Join-Path $wDir $f) $f }
Start-ChainRun $wc test
foreach ($f in @(1..48 | ForEach-Object { "m$_.md" }) + 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt') { Add-Approval $wc -ItemPath (Join-Path $wDir $f) -Decision approved -Named }
$c = Get-ArmBApproved $wc
Assert-True ($c.Count -eq 49 -and $c.Limit -eq 50) "a 3-message WhatsApp counts once ($($c.Count) of $($c.Limit))"
Assert-Throws { Add-Approval $wc -ItemPath (Join-Path $wDir 'm49.md') -Decision approved } 'so a bare yes is still refused at 49'
Add-Approval $wc -ItemPath (Join-Path $wDir 'email-2.txt') -Decision approved -Named
Assert-Equal 50 (Get-ArmBApproved $wc).Count 'Email 2 is its own item'

# Arm-B prospects waiting on review do not reduce new picks.
$np = New-ChainLane 3
Add-Content (Join-Path $np 'lane.md') 'hook_test: on'
foreach ($k in 'UEN:T00TEST1A', 'UEN:T00TEST2A') {
    Add-Company $np @{ key = $k; uen = $k.Substring(4); name = "Co $k"; hook_arm = $(if ($k -eq 'UEN:T00TEST1A') { 'B' } else { 'A' }) }
    foreach ($st in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $np $k $st -Actor agent }
    New-Item -ItemType Directory -Force (Join-Path $np "prospects/$(Get-ProspectSlug (Get-Company $np $k))") | Out-Null
}
$nb = Get-ChainBatch $np
Assert-Equal 2 $nb.NewPicksNeeded 'an arm-B prospect at pack-ready does not reduce new picks'
Assert-Equal 2 @($nb.Prospects).Count 'it is still in the batch for review'
Set-Content (Join-Path $np 'lane.md') ((Get-Content (Join-Path $np 'lane.md')) -replace 'hook_test: on', '')
Assert-Equal 1 (Get-ChainBatch $np).NewPicksNeeded 'with the test off it counts as before'

Complete-Test
