# Tests for scripts/outreach-send/Write-HookReview.ps1 and Add-HookReviewAnswer, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -Force -DisableNameChecking
$write = Join-Path $PSScriptRoot '..\scripts\outreach-send\Write-HookReview.ps1'

function New-ReviewLane {
    # Two arm-B companies (email + 2-message WhatsApp; email + LinkedIn) and one arm-A company, all at pack-ready.
    $ws = New-TestLane
    $lane = Join-Path $ws 'lanes/bt'
    New-Item -ItemType Directory $lane | Out-Null
    Set-Content (Join-Path $lane 'lane.md') 'hook_test: on'
    $d = @{}
    foreach ($c in @(@('UEN:T00TEST1A', 'Alpha Build', 'B'), @('UEN:T00TEST2A', 'Beta Works', 'B'), @('UEN:T00TEST3A', 'Gamma Co', 'A'))) {
        Add-Company $lane @{ key = $c[0]; uen = $c[0].Substring(4); name = $c[1]; hook_arm = $c[2] }
        foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $lane $c[0] $s -Actor agent }
        $d[$c[1]] = Join-Path $lane "prospects/$(Get-ProspectSlug (Get-Company $lane $c[0]))"
        New-Item -ItemType Directory (Join-Path $d[$c[1]] 'outbox') -Force | Out-Null
    }
    $a = Join-Path $d['Alpha Build'] 'outbox'; $b = Join-Path $d['Beta Works'] 'outbox'
    Set-Content (Join-Path $a 'email.txt') "To: a@example.com`nSubject: Your tender`n`nAlpha hook line`nMore text"
    Set-Content (Join-Path $a 'whatsapp.txt') "To: 90000001`n`nAlpha WhatsApp hook`nmore"
    Set-Content (Join-Path $a 'whatsapp-2.txt') "To: 90000001`n`nSecond message"
    Set-Content (Join-Path $d['Alpha Build'] 'selling-case.md') "# Case`n`n## Hook (arm B)`n`nHook fact: Alpha won a 2026 tender. Source: https://example.com/alpha"
    Set-Content (Join-Path $b 'email.txt') "To: b@example.com`nSubject: Hi`n`nBeta hook line"
    Set-Content (Join-Path $b 'linkedin-note-1.txt') "To: https://www.linkedin.com/in/example-beta`n`nBeta note hook"
    Set-Content (Join-Path $d['Gamma Co'] 'outbox/email.txt') "To: g@example.com`nSubject: Hi`n`nGamma text"
    Start-ChainRun $lane test
    [pscustomobject]@{ Ws = $ws; Lane = $lane; A = $a; B = $b; Map = (Join-Path $lane 'hook-review.csv'); Md = (Join-Path $ws 'working/hook-review-bt.md') }
}

# Four items B1-B4; arm A absent; the WhatsApp's two messages share one number.
$t = New-ReviewLane
$r = & $write -LaneDir $t.Lane
Assert-Equal $t.Md $r.Path 'review file in the workspace working folder'
Assert-Equal 4 $r.Listed 'four arm-B items listed'
Assert-Equal 'number,item,version,content,listed' ((Get-Content $t.Map -TotalCount 1) -replace '"', '') 'map columns'
$map = @(Import-Csv $t.Map)
Assert-Equal 5 $map.Count 'one map row per file'
Assert-Equal 2 @($map | Where-Object number -EQ '2').Count 'the WhatsApp messages share B2'
Assert-Equal '1,2,3,4' (($map.number | Select-Object -Unique) -join ',') 'numbered B1 to B4'
Assert-True (-not ($map.item -match 'gamma')) 'arm-A items are not listed'
$text = Get-Content $t.Md -Raw
Assert-True ($text -match '\*\*Alpha hook line\*\*') 'hook line in bold'
Assert-True ($text -match 'Alpha won a 2026 tender' -and $text -match 'https://example.com/alpha') 'hook fact with its source'
Assert-True ($text -match 'Second message') 'full text of every message'
Assert-True ($text -match 'Hook fact: missing') 'a missing fact shows as missing'
Assert-Equal 'Beta Works' ($r.MissingFact -join ',') 'company without the fact line reported'
Assert-True ($text -match '0 of 50' -and $text -match '0 of 3') 'header counts'
$json = $r | ConvertTo-Json -Depth 5
Assert-True ($json -notmatch 'hook line|Second message|example') 'the return holds no message text'
Assert-Equal 'Alpha Build,whatsapp,False' ("$($r.Items[1].company),$($r.Items[1].channel),$($r.Items[1].changed)") 'items give company, channel, changed'

# AE3: approved at an old version is listed again marked changed.
$t = New-ReviewLane
Add-Approval $t.Lane -ItemPath (Join-Path $t.A 'email.txt') -Decision approved -Named
$r = & $write -LaneDir $t.Lane
Assert-Equal 3 $r.Listed 'an approved item is not listed'
Set-Content (Join-Path $t.A 'email.txt') "To: a@example.com`nSubject: Your tender`n`nEdited hook"
$r = & $write -LaneDir $t.Lane
Assert-Equal 4 $r.Listed 'an edited approved item is listed again'
Assert-Equal 1 $r.Changed 'and counted changed'
Assert-True ((Get-Content $t.Md -Raw) -match 'changed - re-approve') 'marked changed in the file'

# AE2: plain rejection drops an item; a redraft returns once its file changes.
$t = New-ReviewLane
Add-Approval $t.Lane -ItemPath (Join-Path $t.B 'email.txt') -Decision rejected -Note 'rejected via hook-review test'
Add-Approval $t.Lane -ItemPath (Join-Path $t.B 'linkedin-note-1.txt') -Decision rejected -Note 'redraft: shorter'
Assert-Equal 2 (& $write -LaneDir $t.Lane).Listed 'rejected and redraft items are not listed'
Set-Content (Join-Path $t.B 'linkedin-note-1.txt') "To: https://www.linkedin.com/in/example-beta`n`nShorter note"
$r = & $write -LaneDir $t.Lane
Assert-Equal 3 $r.Listed 'the redrafted item is listed once changed'
Assert-True (-not (@(Import-Csv $t.Map).item -match 'beta.*email')) 'the plainly rejected item stays off'

# AE4: at 3 arm-B WhatsApp incidents the WhatsApp is not listed, the email is.
$t = New-ReviewLane
foreach ($n in 1..3) { Add-HookIncident $t.Lane 'UEN:T00TEST1A' whatsapp blocked }
$r = & $write -LaneDir $t.Lane
Assert-True ($r.Paused -and $r.Incidents -eq 3 -and $r.PauseAt -eq 3) 'paused at 3 of 3'
Assert-Equal 3 $r.Listed 'the WhatsApp is not listed'
Assert-True (-not (@($r.Items).channel -contains 'whatsapp')) 'no WhatsApp item'
Assert-True ((Get-Content $t.Md -Raw) -match '3 of 3') 'header shows 3 of 3'

# At 50 approved the header says so and the file continues.
$t = New-ReviewLane
$extra = Join-Path (Split-Path $t.B -Parent) 'm'
New-Item -ItemType Directory $extra | Out-Null
foreach ($n in 1..50) { Set-Content (Join-Path $extra "m$n.md") "m$n"; Add-Approval $t.Lane -ItemPath (Join-Path $extra "m$n.md") -Decision approved -Named }
$r = & $write -LaneDir $t.Lane
Assert-True ($r.Approved -eq 50 -and $r.FirstN -eq 50) '50 of 50'
Assert-True ((Get-Content $t.Md -Raw) -match 'reached') 'header says the 50 are reached'
Assert-Equal 4 $r.Listed 'items still listed after 50'

# Listed 8 days ago at the same version: dropped and reported once.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
$old = (Get-Date).AddDays(-8).ToString('yyyy-MM-dd')
@(Import-Csv $t.Map) | ForEach-Object { if ($_.number -eq '1') { $_.listed = $old }; $_ } | Export-Csv $t.Map -NoTypeInformation -Encoding utf8
$r = & $write -LaneDir $t.Lane
Assert-Equal 1 @($r.Dropped).Count 'the stale item is dropped'
Assert-Equal 'Alpha Build,email' ("$($r.Dropped[0].company),$($r.Dropped[0].channel)") 'dropped item named by company and channel'
Assert-Equal 3 $r.Listed 'and not listed'
$r = & $write -LaneDir $t.Lane
Assert-Equal 0 @($r.Dropped).Count 'reported only once'
Assert-Equal 3 $r.Listed 'still not listed'

# U3. AE1: 'B yes all' approves every file of every item, named.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
$a = Add-HookReviewAnswer -LaneDir $t.Lane -Reply 'B yes all'
Assert-Equal '1,2,3,4' (@($a.Approved).number -join ',') 'every listed number approved'
$rows = @(Import-Csv (Join-Path $t.Lane 'approvals.csv'))
Assert-Equal 5 @($rows | Where-Object { $_.decision -eq 'approved' -and $_.note -like 'named via hook-review *' }).Count 'one named row per file'
Assert-Equal 'UEN:T00TEST1A,whatsapp,outbox/whatsapp.txt' ("$($a.Approved[1].key),$($a.Approved[1].channel),$($a.Approved[1].file)") 'approved item gives key, channel, first file'
Assert-Equal 0 (& $write -LaneDir $t.Lane).Listed 'nothing left to review'

# AE2: 'B yes except 2' approves the rest and rejects 2.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
$a = Add-HookReviewAnswer -LaneDir $t.Lane -Reply 'B yes except 2'
Assert-True ((@($a.Approved).number -join ',') -eq '1,3,4' -and ($a.Rejected -join ',') -eq '2') '1, 3, 4 approved; 2 rejected'
Assert-Equal 2 @(Import-Csv (Join-Path $t.Lane 'approvals.csv') | Where-Object { $_.decision -eq 'rejected' -and $_.note -like 'rejected via hook-review *' }).Count 'both WhatsApp messages rejected'
Assert-Equal 0 (& $write -LaneDir $t.Lane).Listed 'the rejected item is not listed again'

# A note wins over any yes line.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
$a = Add-HookReviewAnswer -LaneDir $t.Lane -Reply "B yes except 3`nB 3: shorter opener"
Assert-True (-not $a.Rejected -and $a.Redraft[0].number -eq 3 -and $a.Redraft[0].note -eq 'shorter opener') 'except plus a note is a redraft'
Assert-True (@(Import-Csv (Join-Path $t.Lane 'approvals.csv')).note -contains 'redraft: shorter opener') 'redraft note recorded'
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
$a = Add-HookReviewAnswer -LaneDir $t.Lane -Reply "B yes all`r`nB2: warmer"
Assert-True ((@($a.Approved).number -join ',') -eq '1,3,4' -and $a.Redraft[0].number -eq 2) 'yes all plus a note: the note wins for its number'

# AE3: an edit after the build is reported changed; the same text with CRLF endings is approved at its new version.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
Set-Content (Join-Path $t.A 'email.txt') "To: a@example.com`nSubject: Your tender`n`nEdited hook"
[IO.File]::WriteAllText((Join-Path $t.B 'email.txt'), "To: b@example.com`r`nSubject: Hi`r`n`r`nBeta hook line`r`n")
$newRef = Get-ApprovalRef $t.Lane (Join-Path $t.B 'email.txt')
$a = Add-HookReviewAnswer -LaneDir $t.Lane -Reply 'B yes all'
Assert-Equal '1' ($a.Changed -join ',') 'the edited item is reported changed'
$rows = @(Import-Csv (Join-Path $t.Lane 'approvals.csv'))
Assert-True (-not ($rows.item -match 'alpha.*email')) 'no row for the changed item'
Assert-Equal $newRef.version (@($rows | Where-Object item -EQ $newRef.item)[0].version) 'a copied-back draft with the same text is approved at its new version'

# Bad replies and a missing chain-run marker throw before writing.
$t = New-ReviewLane
& $write -LaneDir $t.Lane | Out-Null
Assert-Throws { Add-HookReviewAnswer -LaneDir $t.Lane -Reply 'B yes some' } 'an unknown form throws'
Assert-Throws { Add-HookReviewAnswer -LaneDir $t.Lane -Reply "B yes all`nB 9: x" } 'an unknown number throws'
Remove-Item (Join-Path $t.Lane 'chain-run.active')
Assert-Throws { Add-HookReviewAnswer -LaneDir $t.Lane -Reply 'B yes all' } 'no chain-run marker throws'
Assert-True (-not (Test-Path (Join-Path $t.Lane 'approvals.csv'))) 'nothing written'

# AE5: after the build a bare approval of an arm-B item is still refused below 50.
Start-ChainRun $t.Lane test
Assert-Throws { Add-Approval $t.Lane -ItemPath (Join-Path $t.A 'email.txt') -Decision approved } 'a bare yes cannot approve an arm-B item'

# Kind: a positive arm-B item is not listed and a bare yes approves it; negative and unknown Kind are listed.
$t = New-ReviewLane
$case = Join-Path (Split-Path $t.A -Parent) 'selling-case.md'
Set-Content $case "## Hook (arm B)`nHook fact: Alpha won a 2026 tender. Source: https://example.com/alpha Kind: positive"
$r = & $write -LaneDir $t.Lane
Assert-Equal 2 $r.Listed 'a positive-kind arm-B item is not listed'
Assert-True (-not (@(Import-Csv $t.Map).item -match 'alpha')) 'and has no map row'
Add-Approval $t.Lane -ItemPath (Join-Path $t.A 'email.txt') -Decision approved
Assert-Equal 1 @(Import-Csv (Join-Path $t.Lane 'approvals.csv')).Count 'a bare yes approves it without naming'
foreach ($kind in 'Kind: negative', 'Kind: maybe') {
    Set-Content $case "## Hook (arm B)`nHook fact: Alpha won a 2026 tender. Source: https://example.com/alpha $kind"
    Assert-Equal 3 (& $write -LaneDir $t.Lane).Listed "'$kind' stays gated and listed"
}
Assert-True ((Get-Content $t.Md -Raw) -match 'https://example.com/alpha') 'the source is read when a Kind follows it'

# The WhatsApp incident pause still applies to a positive-kind arm-B company.
$t = New-ReviewLane
Set-Content (Join-Path (Split-Path $t.A -Parent) 'selling-case.md') "## Hook (arm B)`nHook fact: Alpha won a 2026 tender. Source: https://example.com/alpha Kind: positive"
foreach ($n in 1..3) { Add-HookIncident $t.Lane 'UEN:T00TEST1A' whatsapp blocked }
$r = & $write -LaneDir $t.Lane
Assert-True ($r.Paused -and $r.Incidents -eq 3) 'positive-kind incidents still count toward the pause'

# Test off: only the empty map is written.
$t = New-ReviewLane
Set-Content (Join-Path $t.Lane 'lane.md') 'daily_target: 3'
$r = & $write -LaneDir $t.Lane
Assert-True ($r.Listed -eq 0 -and -not (Test-Path $t.Md) -and @(Import-Csv $t.Map).Count -eq 0) 'test off writes only the empty map'

Complete-Test
