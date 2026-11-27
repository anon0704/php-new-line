# Tests for scripts/prospect-engine/Register.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$lane = New-TestLane
Add-Company $lane @{ key = 'UEN:T00TEST1A'; uen = 'T00TEST1A'; name = 'EXAMPLE BUILDERS PTE. LTD.'; sources = 'bca' }
Assert-Equal 'found' (Read-Register $lane)[0].status 'new company starts at found'

Set-ProspectStatus $lane 'UEN:T00TEST1A' 'qualified' -Actor engine
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'selected' -Actor engine
Assert-Throws { Set-ProspectStatus $lane 'UEN:T00TEST1A' 'found' -Actor engine } 'backward move is refused'
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'qualified' -Actor runner -Reason 'skipped'
Assert-Equal 'yes' (Read-Register $lane)[0].skipped 'a skipped pick is marked'

Set-ProspectStatus $lane 'UEN:T00TEST1A' 'selected' -Actor engine
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'not-qualified' -Actor agent -Reason 'no phone'
Assert-Equal 'no phone' (Read-Register $lane)[0].reasons 'failure reason stored'
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'qualified' -Actor engine
Assert-Equal '' (Read-Register $lane)[0].reasons 'reasons cleared on return to qualified'

foreach ($s in 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $lane 'UEN:T00TEST1A' $s -Actor agent }
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'meeting-booked' -Actor agent
$log = Get-StatusLog $lane
Assert-True ([bool]($log | Where-Object { $_.to -eq 'replied' -and $_.positive -eq 'yes' })) 'jump to meeting-booked logs a positive reply'
Assert-Equal 13 @($log).Count 'every change is logged'

Set-ProspectStatus $lane 'UEN:T00TEST1A' 'closed' -Actor agent
Assert-Throws { Set-ProspectStatus $lane 'UEN:T00TEST1A' 'qualified' -Actor engine } 'closed is final'

Add-Company $lane @{ key = 'NAME:EXAMPLE TRADING'; name = 'EXAMPLE TRADING'; digital = '2/4: website, Facebook'; agency = 'yes' }
Add-Company $lane @{ key = 'UEN:T00TEST2B'; uen = 'T00TEST2B'; name = 'EXAMPLE TRADING PTE. LTD.'; phone = '61234567' }
Add-Evidence $lane ([pscustomobject]@{ key = 'NAME:EXAMPLE TRADING'; record_id = 'r-1'; source = 'mcf'; captured = '2026-10-01'; grade = ''; detail = 'ad'; licence = '' })
Merge-Company $lane 'UEN:T00TEST2B' 'NAME:EXAMPLE TRADING'
Assert-Equal 2 @(Read-Register $lane).Count 'merge keeps one row'
Assert-Equal 1 @(Get-Evidence $lane 'UEN:T00TEST2B').Count 'evidence of the merged-away key follows the kept company'
Assert-Equal 'UEN:T00TEST2B' (Get-MergedInto $lane)['NAME:EXAMPLE TRADING'] 'merge recorded so a refresh does not re-add it'
Assert-Equal '2/4: website, Facebook' (Get-Company $lane 'UEN:T00TEST2B').digital 'a merge keeps the digital presence score'
Assert-Equal 'yes' (Get-Company $lane 'UEN:T00TEST2B').agency 'a merge keeps the agency mark'
Assert-Throws { Add-Company $lane @{ key = 'UEN:T00TEST2B' } } 'duplicate key refused'

Add-MatchAnswer $lane 'A' 'B' 'no'
Assert-Equal 'no' (Get-MatchAnswer $lane 'B' 'A') 'match answer found either way round'

Add-UnresolvedAd $lane ([pscustomobject]@{ record_id = 'ad-1'; posted_by = 'Example Recruiters'; title = 'Accounts Assistant'; resolved_key = '' })
Add-UnresolvedAd $lane ([pscustomobject]@{ record_id = 'ad-1'; posted_by = 'Example Recruiters'; title = 'Accounts Assistant'; resolved_key = '' })
Assert-Equal 1 @(Get-UnresolvedAd $lane).Count 'unresolved ad stored once'
Resolve-UnresolvedAd $lane 'ad-1' 'UEN:T00TEST2B'
Assert-Equal 0 @(Get-UnresolvedAd $lane).Count 'resolved ad leaves the list'

# One run per lane: a second batch on the same lane from another process is refused until the first ends.
Start-RegisterBatch $lane
$other = Start-Job -ScriptBlock { param($m, $l) Import-Module $m; try { Start-RegisterBatch $l; 'opened' } catch { 'refused' } } -ArgumentList (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1'), $lane
Assert-Equal 'refused' ($other | Wait-Job | Receive-Job) 'a second run on the same lane is refused'
Complete-RegisterBatch
$again = Start-Job -ScriptBlock { param($m, $l) Import-Module $m; Start-RegisterBatch $l; Complete-RegisterBatch; 'opened' } -ArgumentList (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1'), $lane
Assert-Equal 'opened' ($again | Wait-Job | Receive-Job) 'the lane is free again once the run ends'

# A register written before the digital column existed gains it on first use.
$old = New-TestLane
Set-Content (Join-Path $old 'prospects.csv') -Encoding utf8 -Value @('"key","uen","name","status"', '"UEN:T1","T1","OLD CO","qualified"')
Update-Company $old 'UEN:T1' @{ digital = '2/4: website, LinkedIn' }
Assert-Equal '2/4: website, LinkedIn' (Get-Company $old 'UEN:T1').digital 'an old register gains the digital column'
Remove-Item -Recurse -Force $old

# contacts-found sits between selected and pack-ready.
$cf = New-TestLane
Add-Company $cf @{ key = 'UEN:T00CF1'; uen = 'T00CF1'; name = 'EXAMPLE CF ONE' }
Add-Company $cf @{ key = 'UEN:T00CF2'; uen = 'T00CF2'; name = 'EXAMPLE CF TWO' }
Assert-Throws { Set-ProspectStatus $cf 'UEN:T00CF1' 'contacts-found' -Actor agent } 'found -> contacts-found is refused'
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $cf 'UEN:T00CF1' $s -Actor agent }
Assert-Equal 'pack-ready' (Get-Company $cf 'UEN:T00CF1').status 'selected -> contacts-found -> pack-ready allowed'
foreach ($s in 'qualified', 'selected', 'contacts-found') { Set-ProspectStatus $cf 'UEN:T00CF2' $s -Actor agent }
Assert-Throws { Set-ProspectStatus $cf 'UEN:T00CF2' 'selected' -Actor agent } 'contacts-found -> selected is refused'
Set-ProspectStatus $cf 'UEN:T00CF2' 'qualified' -Actor runner -Reason 'dropped'
Assert-Equal 'qualified' (Get-Company $cf 'UEN:T00CF2').status 'contacts-found -> qualified allowed'
Assert-Equal 'yes' (Get-Company $cf 'UEN:T00CF2').skipped 'a dropped contacts-found pick is marked skipped'
Set-ProspectStatus $cf 'UEN:T00CF1' 'qualified' -Actor runner -Reason 'no route'
Assert-Equal 'qualified' (Get-Company $cf 'UEN:T00CF1').status 'pack-ready -> qualified allowed'
Assert-Equal 'yes' (Get-Company $cf 'UEN:T00CF1').skipped 'a pack-ready pick with no route is marked skipped'
Remove-Item -Recurse -Force $cf

Remove-Item -Recurse -Force $lane
Complete-Test
