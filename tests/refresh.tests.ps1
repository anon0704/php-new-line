# Tests for Invoke-Refresh.ps1 with the contractors collector, on invented data.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $engine 'Register.psm1') -Force
Import-Module (Join-Path $engine 'Acra.psm1') -Force

$lane = New-TestLane
$fence = '```'
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_x, hdb=d_y',
    'refresh_days: 30', 'require: phone, website', 'points: datasets, grade', 'daily_target: 2', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)

function Write-Raw($source, $lines) {
    $d = Join-Path $lane "raw/$source"; New-Item -ItemType Directory -Force $d | Out-Null
    Set-Content (Join-Path $d '2026-10-01.csv') -Encoding utf8 -Value $lines
}
Write-Raw 'bca' @('uen,company_name,tel_no,grade,workhead', 'T00TEST1A,EXAMPLE BUILDERS PTE. LTD.,61234567,B1,CW01', 'T00TEST2B,QUIET WORKS PTE. LTD.,,C1,CR06', 'T00TEST3C,GONE PTE. LTD.,62223333,A1,CW01')
Write-Raw 'hdb' @('uen,name,tel_no,email', 'T00TEST1A,Example Builders Pte Ltd,61234567,info@examplebuilders.invalid')

$acraSrc = Join-Path $lane 'acra.csv'
Set-Content $acraSrc -Encoding utf8 -Value @('uen,entity_name,uen_status_desc', 'T00TEST1A,EXAMPLE BUILDERS PTE. LTD.,Registered', 'T00TEST2B,QUIET WORKS PTE. LTD.,Registered', 'T00TEST3C,GONE PTE. LTD.,Deregistered')
$cache = Join-Path $lane 'acra-live.csv'
Update-AcraCache -SourceCsv $acraSrc -CachePath $cache | Out-Null

$refresh = Join-Path $engine 'Invoke-Refresh.ps1'
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
$reg = Read-Register $lane
Assert-Equal 3 @($reg).Count 'one row per company across two datasets'
$a = $reg | Where-Object key -EQ 'UEN:T00TEST1A'
Assert-Equal 'bca;hdb' $a.sources 'company in two datasets lists both'
Assert-Equal 'qualified' $a.status 'live company with a phone is qualified'
Assert-Equal 'examplebuilders.invalid' $a.website 'website taken from a company email domain'
Assert-Equal 'no phone' ($reg | Where-Object key -EQ 'UEN:T00TEST2B').reasons 'missing phone recorded'
Assert-Equal 'not live in ACRA' ($reg | Where-Object key -EQ 'UEN:T00TEST3C').reasons 'deregistered company recorded'
$d1 = @(Get-Evidence $lane 'UEN:T00TEST1A' | ForEach-Object detail) -join '|'
Assert-True ($d1 -like '*fact Workheads: CW01*') 'workhead kept in the evidence detail'
Assert-True ($d1 -like '*fact Registry email: info@examplebuilders.invalid*') 'registry email kept in the evidence detail'
Assert-True ((@(Get-Evidence $lane 'UEN:T00TEST2B' | ForEach-Object detail) -join '|') -notlike '*Registry email*') 'no email detail when the dataset row has none'
$evidenceCount = @(Get-Evidence $lane).Count
$logCount = @(Get-StatusLog $lane).Count

& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-Equal $evidenceCount @(Get-Evidence $lane).Count 'unchanged refresh adds no evidence'
Assert-Equal $logCount @(Get-StatusLog $lane).Count 'unchanged refresh changes no status'

Write-Raw 'bca' @('uen,company_name,tel_no,grade,workhead', 'T00TEST1A,EXAMPLE BUILDERS PTE. LTD.,61234567,A2,CW01', 'T00TEST2B,QUIET WORKS PTE. LTD.,68889999,C1,CR06', 'T00TEST3C,GONE PTE. LTD.,62223333,A1,CW01')
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
$reg = Read-Register $lane
Assert-Equal 'A2' ($reg | Where-Object key -EQ 'UEN:T00TEST1A').grade 'grade change recorded'
Assert-Equal 'qualified' ($reg | Where-Object key -EQ 'UEN:T00TEST2B').status 'failure clears when a phone appears'

$other = New-TestLane
Add-Company $other @{ key = 'UEN:T00TEST1A'; uen = 'T00TEST1A'; name = 'EXAMPLE BUILDERS PTE. LTD.' }
& $refresh -LaneDir $lane -AcraCache $cache -OtherLaneDirs $other -NoDownload | Out-Null
Assert-Equal (Split-Path $other -Leaf) (Read-Register $lane | Where-Object key -EQ 'UEN:T00TEST1A').other_lanes 'overlap with another lane recorded'

# Name-only rows: merged into the UEN row only when exactly one live company has that name.
Set-Content $acraSrc -Encoding utf8 -Value @('uen,entity_name,uen_status_desc', 'T00TEST1A,EXAMPLE BUILDERS PTE. LTD.,Registered', 'T00TEST2B,QUIET WORKS PTE. LTD.,Registered',
    'T00TEST4D,TWIN WORKS,Registered', 'T00TEST4E,TWIN WORKS,Registered', 'T00TEST7G,SOLO WORKS,Registered')
Update-AcraCache -SourceCsv $acraSrc -CachePath $cache | Out-Null
Write-Raw 'hdb' @('uen,name,tel_no,email', ',Twin Works,63334444,', 'T00TEST1A,Example Builders Pte Ltd,61234567,info@examplebuilders.invalid')
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-True ([bool](Read-Register $lane | Where-Object key -EQ 'NAME:TWIN WORKS')) 'name shared by two live companies stays a name-only row'
Write-Raw 'hdb' @('uen,name,tel_no,email', 'T00TEST4D,Twin Works,63334444,', 'T00TEST1A,Example Builders Pte Ltd,61234567,info@examplebuilders.invalid')
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-True ([bool](Read-Register $lane | Where-Object key -EQ 'NAME:TWIN WORKS')) 'ambiguous name is not merged into the first UEN seen'

Add-Company $lane @{ key = 'NAME:SOLO WORKS'; name = 'Solo Works' }
Add-Evidence $lane ([pscustomobject]@{ key = 'NAME:SOLO WORKS'; record_id = 'hand|solo'; source = 'hand'; captured = '2026-10-01'; grade = ''; detail = ''; licence = '' })
Write-Raw 'hdb' @('uen,name,tel_no,email', 'T00TEST7G,Solo Works,65556666,', 'T00TEST1A,Example Builders Pte Ltd,61234567,info@examplebuilders.invalid')
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-True (-not (Read-Register $lane | Where-Object key -EQ 'NAME:SOLO WORKS')) 'name-only row merged once its single UEN appears'
Assert-Equal 2 @(Get-Evidence $lane 'UEN:T00TEST7G').Count 'its earlier evidence follows the UEN row'
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-True (-not (Read-Register $lane | Where-Object key -EQ 'NAME:SOLO WORKS')) 'merged row is not re-added on the next refresh'

# A source name that differs from ACRA's name keeps ACRA's current name in the evidence detail.
$cur = New-TestLane
Copy-Item (Join-Path $lane 'lane.md') (Join-Path $cur 'lane.md')
$d = Join-Path $cur 'raw/hdb'; New-Item -ItemType Directory -Force $d | Out-Null
Set-Content (Join-Path $d '2026-10-01.csv') -Encoding utf8 -Value @('uen,name,tel_no,email', 'T00TEST9Z,Old Name Builders,61230000,')
$curSrc = Join-Path $cur 'acra.csv'; $curCache = Join-Path $cur 'acra-live.csv'
Set-Content $curSrc -Encoding utf8 -Value @('uen,entity_name,uen_status_desc', 'T00TEST9Z,NEW NAME CONSTRUCTION PTE. LTD.,Registered')
Update-AcraCache -SourceCsv $curSrc -CachePath $curCache | Out-Null
& $refresh -LaneDir $cur -AcraCache $curCache -NoDownload | Out-Null
Assert-True ((@(Get-Evidence $cur 'UEN:T00TEST9Z' | ForEach-Object detail) -join '|') -like '*fact Current company name: NEW NAME CONSTRUCTION PTE. LTD.*') 'ACRA current name kept when the source name differs'
# A refresh runs only when due: the last completed refresh decides.
$done = Join-Path $lane 'raw/last-refresh.txt'
Assert-True (Test-Path $done) 'a refresh creates its date record'
(Get-Item $done).LastWriteTime = Get-Date
$before = (Get-Content (Join-Path $lane 'prospects.csv') -Raw)
$c = & $refresh -LaneDir $lane -CheckDue
Assert-True (-not $c.Due) 'a fresh refresh is not due, and the check needs no ACRA cache'
Assert-Equal ((Get-Date).AddDays(30).ToString('yyyy-MM-dd')) $c.NextDue 'next due date follows refresh_days'
$r = & $refresh -LaneDir $lane -AcraCache (Join-Path $lane 'missing.csv')
Assert-True (-not $r.Due) 'a refresh inside the cadence returns not due'
Assert-Equal $before (Get-Content (Join-Path $lane 'prospects.csv') -Raw) 'a refresh that is not due changes nothing'
(Get-Item $done).LastWriteTime = (Get-Date).Date.AddDays(-30).AddHours(23)
Assert-True (& $refresh -LaneDir $lane -CheckDue).Due 'due by calendar day, not by hours'
(Get-Item $done).LastWriteTime = (Get-Date).AddDays(2)
Assert-True (& $refresh -LaneDir $lane -CheckDue).Due 'a date in the future counts as due'
(Get-Item $done).LastWriteTime = Get-Date
Assert-True (& $refresh -LaneDir $lane -AcraCache $cache -NoDownload -Force).Due 'Force refreshes anyway'
(Get-Item $done).LastWriteTime = (Get-Date).AddDays(-40)
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-True (& $refresh -LaneDir $lane -CheckDue).Due 'a rerun on old downloads does not reset the cadence'
Remove-Item $done
Set-Content (Join-Path $lane 'raw/bca/2026-10-01.sha256') -Value 'abc'
Assert-True (-not (& $refresh -LaneDir $lane -CheckDue).Due) 'a lane refreshed before the record existed falls back to its newest download'

Set-ProspectStatus $lane 'UEN:T00TEST1A' 'selected' -Actor engine
Set-ProspectStatus $lane 'UEN:T00TEST1A' 'not-qualified' -Actor agent -Reason 'not owner-led'
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload -Force | Out-Null
Assert-Equal 'not-qualified' (Get-Company $lane 'UEN:T00TEST1A').status 'a refresh keeps a not owner-led company out'

Remove-Item -Recurse -Force $lane, $other, $cur
Complete-Test
