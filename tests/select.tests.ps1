# Tests for Select-Prospects.ps1, on invented companies.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $engine 'Register.psm1') -Force
$select = Join-Path $engine 'Select-Prospects.ps1'

$lane = New-TestLane
$fence = '```'
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
    'require: website', 'daily_target: 2', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)

function New-Q($key, $seen, $website) {
    Add-Company $lane @{ key = $key; uen = $key; name = "$key PTE. LTD."; sources = 'bca'; website = $website }
    Update-Company $lane $key @{ first_seen = $seen }
    Set-ProspectStatus $lane $key 'qualified' -Actor engine
}
New-Q 'T1' '2026-10-03' 't1.invalid'
New-Q 'T2' '2026-10-01' 't2.invalid'
New-Q 'T3' '2026-10-02' 't3.invalid'
New-Q 'T4' '2026-10-01' ''
New-Q 'T5' '2026-10-04' 't5.invalid'

$r = & $select -LaneDir $lane
Assert-Equal 'T2,T3' ($r.Picked -join ',') 'oldest first seen first'
Assert-Equal 'T4' ($r.NeedsWebsite -join ',') 'company without website listed for lookup, not picked'

& $select -LaneDir $lane -Confirm -Skip 'T3' | Out-Null
Assert-True ((Get-Content (Join-Path $lane 'prospects/t2-t2/identity.md') -Raw) -notmatch 'Digital presence|Why picked') 'identity.md carries no score or pick reason'
$reg = Read-Register $lane
Assert-Equal 'qualified' ($reg | Where-Object key -EQ 'T3').status 'skipped pick returns to qualified'
Assert-True (Test-Path (Join-Path $lane 'prospects/t2-t2/identity.md')) 'folder created for a kept pick'
Assert-True (-not (Test-Path (Join-Path $lane 'prospects/t3-t3'))) 'no folder for a skipped pick'
Assert-True (-not ($reg | Where-Object key -EQ 'T2').hook_arm) 'a confirmed pick gets no arm (collateral-prep assigns it)'

$r = & $select -LaneDir $lane -NoWebsiteKeys 'T4'
Assert-Equal 'no website' (Read-Register $lane | Where-Object key -EQ 'T4').reasons 'no website found is recorded'
Assert-Equal 0 @($r.Picked).Count 'marking no-website companies picks nothing'
$r = & $select -LaneDir $lane
Assert-Equal 'T1,T5' ($r.Picked -join ',') 'a waiting pick never blocks a new batch; a skipped company sorts behind a newer one'
Assert-Equal 'T2' ($r.AlreadySelected -join ',') 'picks still waiting for their pack are reported, not re-picked'
$again = & $select -LaneDir $lane -Confirm
Assert-True (@($again.Existing | Where-Object { $_ -like '*t2-t2' }).Count -eq 1) 'a confirm lists folders that already exist'
Assert-True (-not @(Read-Register $lane | Where-Object hook_arm).Count) 'picking never assigns an arm'

# Two companies with the same name each get their own folder.
$twin = New-TestLane
Set-Content (Join-Path $twin 'lane.md') -Encoding utf8 -Value (Get-Content (Join-Path $lane 'lane.md'))
foreach ($u in 'T8', 'T9') {
    Add-Company $twin @{ key = "UEN:$u"; uen = $u; name = 'SAME NAME PTE. LTD.'; sources = 'bca'; website = 'same.invalid' }
    Set-ProspectStatus $twin "UEN:$u" 'qualified' -Actor engine
}
& $select -LaneDir $twin | Out-Null
$made = (& $select -LaneDir $twin -Confirm).Folders
Assert-Equal 2 @($made).Count 'companies sharing a name get separate folders'

# A lane where no company has a website lists only as many for lookup as there are places.
$bare = New-TestLane
Set-Content (Join-Path $bare 'lane.md') -Encoding utf8 -Value (Get-Content (Join-Path $lane 'lane.md'))
foreach ($u in 'B1', 'B2', 'B3', 'B4') { Add-Company $bare @{ key = $u; uen = $u; name = "$u PTE. LTD."; sources = 'bca' }; Set-ProspectStatus $bare $u 'qualified' -Actor engine }
Assert-Equal 2 @((& $select -LaneDir $bare).NeedsWebsite).Count 'website lookups are capped at the daily target'
& $select -LaneDir $bare -NoWebsiteKeys 'B1, B2' | Out-Null
Assert-Equal 2 @(Read-Register $bare | Where-Object status -EQ 'not-qualified').Count 'a comma-joined list (as pwsh -File passes it) marks each company'


# Facts the evidence rows carry reach identity.md: one bullet per fact present, none when absent.
$facts = New-TestLane
Set-Content (Join-Path $facts 'lane.md') -Encoding utf8 -Value (Get-Content (Join-Path $lane 'lane.md'))
foreach ($u in 'F1', 'F2') {
    Add-Company $facts @{ key = "UEN:$u"; uen = $u; name = "$u WORKS PTE. LTD."; sources = 'bca'; website = "$($u.ToLower()).invalid" }
    Set-ProspectStatus $facts "UEN:$u" 'qualified' -Actor engine
}
Add-Evidence $facts ([pscustomobject]@{ key = 'UEN:F1'; record_id = 'bca|F1|a'; source = 'bca'; captured = '2026-10-01'; grade = 'B1'; detail = 'fact Workheads: CW01; fact Registry email: office@f1.invalid; fact Current company name: F1 BUILDERS PTE. LTD.'; licence = '' })
Add-Evidence $facts ([pscustomobject]@{ key = 'UEN:F1'; record_id = 'bca|F1|b'; source = 'bca'; captured = '2026-10-01'; grade = 'B1'; detail = 'fact Workheads: CR06'; licence = '' })
Add-Evidence $facts ([pscustomobject]@{ key = 'UEN:F1'; record_id = 'bca|F1|c'; source = 'bca'; captured = '2026-10-01'; grade = 'B1'; detail = 'fact Remarks: lorem; ipsum; fact Trade: piling'; licence = '' })
Add-Evidence $facts ([pscustomobject]@{ key = 'UEN:F2'; record_id = 'bca|F2|a'; source = 'bca'; captured = '2026-10-01'; grade = 'B1'; detail = 'Site clerk'; licence = '' })
& $select -LaneDir $facts | Out-Null
& $select -LaneDir $facts -Confirm | Out-Null
$id1 = Get-Content (Join-Path $facts 'prospects/f1-works-f1/identity.md') -Raw
Assert-True ($id1 -like '*- Registry email: office@f1.invalid*') 'registry email in identity.md'
Assert-True ($id1 -like '*- Workheads: CW01, CR06*') 'workheads from every evidence row, once each'
Assert-True ($id1 -like '*- Current company name: F1 BUILDERS PTE. LTD.*') 'current company name in identity.md'
Assert-True ($id1 -like '*- Remarks: lorem; ipsum*') 'a fact value containing "; " stays whole'
Assert-True ($id1 -like '*- Trade: piling*') 'the next fact after a "; " value is still read'
$id2 = Get-Content (Join-Path $facts 'prospects/f2-works-f2/identity.md') -Raw
Assert-True ($id2 -notmatch 'Registry email|Workheads|Current company name') 'no empty bullet when the evidence carries none'
Remove-Item -Recurse -Force $facts

# The pick rank (1-based, in the run's pick order) is logged on each selected row.
$rk = New-TestLane
Set-Content (Join-Path $rk 'lane.md') -Encoding utf8 -Value (Get-Content (Join-Path $lane 'lane.md') | ForEach-Object { $_ -replace '^daily_target: 2', 'daily_target: 3' })
foreach ($u in 'K1', 'K2', 'K3') {
    Add-Company $rk @{ key = $u; uen = $u; name = "$u PTE. LTD."; sources = 'bca'; grade = 'B1'; website = "$($u.ToLower()).invalid" }
    Set-ProspectStatus $rk $u 'qualified' -Actor engine
}
$rr = & $select -LaneDir $rk
$sel = @(Get-StatusLog $rk | Where-Object to -EQ 'selected')
Assert-Equal 3 $sel.Count 'three picks logged as selected'
foreach ($i in 0..2) {
    $k = $rr.Picked[$i]
    Assert-Equal "rank $($i + 1)" ($sel | Where-Object key -EQ $k).reason "pick $($i + 1) logs its rank on the selected row"
}
Remove-Item -Recurse -Force $rk

# A pick made once the live-website check began gets no folder until the check is recorded, and is reported until then.
$wc = New-TestLane
$env:WEBSITE_CHECK_FROM = '2000-01-01'; Import-Module (Join-Path $engine 'Register.psm1') -Force
Set-Content (Join-Path $wc 'lane.md') -Encoding utf8 -Value (Get-Content (Join-Path $lane 'lane.md'))
foreach ($u in 'W1', 'W2') { Add-Company $wc @{ key = $u; uen = $u; name = "$u PTE. LTD."; sources = 'bca'; website = "$($u.ToLower()).invalid" }; Set-ProspectStatus $wc $u 'qualified' -Actor engine }
& $select -LaneDir $wc | Out-Null
Assert-Equal 'W1,W2' ((Get-UncheckedPicks $wc).Key -join ',') 'new picks wait for the website check'
Update-Company $wc 'W1' @{ website_checked = '2026-12-11' }
$c = & $select -LaneDir $wc -Confirm
Assert-Equal 'W2' ($c.Unchecked -join ',') 'an unchecked pick is listed'
Assert-True (Test-Path (Join-Path $wc 'prospects/w1-w1')) 'a checked pick gets its folder'
Assert-True (-not (Test-Path (Join-Path $wc 'prospects/w2-w2'))) 'an unchecked pick gets no folder'
Remove-Item -Recurse -Force $wc
Remove-Item -Recurse -Force $lane, $twin, $bare
Complete-Test
