# Tests for Select-Prospects.ps1, on invented companies.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $engine 'Register.psm1') -Force
$select = Join-Path $engine 'Select-Prospects.ps1'

$lane = New-TestLane
$fence = '```'
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x', 'refresh_days: 30',
    'require: website', 'points: direct, datasets, grade', 'grade_order: A1, A2, B1', 'daily_target: 2', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)

function New-Q($key, $sources, $grade, $website) {
    Add-Company $lane @{ key = $key; uen = $key; name = "$key PTE. LTD."; sources = $sources; grade = $grade; website = $website }
    Set-ProspectStatus $lane $key 'qualified' -Actor engine
}
New-Q 'T1' 'bca' 'B1' 't1.invalid'
New-Q 'T2' 'bca;hdb' 'B1' 't2.invalid'
New-Q 'T3' 'bca' 'A1' 't3.invalid'
New-Q 'T4' 'bca;hdb' 'A1' ''
New-Q 'T5' 'bca;hdb' 'A1' 't5.invalid'; Update-Company $lane 'T5' @{ agency = 'yes' }

$r = & $select -LaneDir $lane
Assert-Equal 'T2,T3' ($r.Picked -join ',') 'more datasets first, then grade; an agency comes after every direct employer'
Assert-Equal 'T4' ($r.NeedsWebsite -join ',') 'company without website listed for lookup, not picked'
Assert-True ((Read-Register $lane | Where-Object key -EQ 'T2').rank_reason -like '*datasets 2*') 'reason stored on the row'

Update-Company $lane 'T2' @{ digital = '3/4: website, LinkedIn, Facebook' }
& $select -LaneDir $lane -Confirm -Skip 'T3' | Out-Null
Assert-True ((Get-Content (Join-Path $lane 'prospects/t2-t2/identity.md') -Raw) -like '*Digital presence: 3/4*') 'digital presence shown in the prospect folder'
$reg = Read-Register $lane
Assert-Equal 'qualified' ($reg | Where-Object key -EQ 'T3').status 'skipped pick returns to qualified'
Assert-True (Test-Path (Join-Path $lane 'prospects/t2-t2/identity.md')) 'folder created for a kept pick'
Assert-True (-not (Test-Path (Join-Path $lane 'prospects/t3-t3'))) 'no folder for a skipped pick'
Assert-True (-not ($reg | Where-Object key -EQ 'T2').hook_arm) 'with the hook test off a confirmed pick gets no arm'

$r = & $select -LaneDir $lane -NoWebsiteKeys 'T4'
Assert-Equal 'no website' (Read-Register $lane | Where-Object key -EQ 'T4').reasons 'no website found is recorded'
Assert-Equal 0 @($r.Picked).Count 'marking no-website companies picks nothing'
$r = & $select -LaneDir $lane
Assert-Equal 'T1,T5' ($r.Picked -join ',') 'a waiting pick never blocks a new batch; a skipped company sorts behind even an agency'
Assert-Equal 'T2' ($r.AlreadySelected -join ',') 'picks still waiting for their pack are reported, not re-picked'
$again = & $select -LaneDir $lane -Confirm
Assert-True (@($again.Existing | Where-Object { $_ -like '*t2-t2' }).Count -eq 1) 'a confirm lists folders that already exist'
Add-Content (Join-Path $lane 'lane.md') 'hook_test: on'
& $select -LaneDir $lane -Confirm | Out-Null
Assert-True ((Read-Register $lane | Where-Object key -EQ 'T2').hook_arm -in 'A', 'B') 'with the hook test on a confirmed pick gets an arm'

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
Remove-Item -Recurse -Force $lane, $twin, $bare
Complete-Test
