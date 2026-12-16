# Tests for sources/MyCareersFuture.psm1 through Invoke-Refresh.ps1, on invented ads.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $engine 'Register.psm1') -Force
Import-Module (Join-Path $engine 'Acra.psm1') -Force
Import-Module (Join-Path $engine 'LaneSettings.psm1') -Force
Import-Module (Join-Path $engine 'sources\MyCareersFuture.psm1') -Force

$lane = New-TestLane
$fence = '```'
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    "${fence}prospect-collection", 'collector: mycareersfuture', 'sources: mcf=api', 'search_terms: accounts assistant',
    'refresh_days: 1', 'max_staff: 200', 'points: repeat, open_days', 'daily_target: 5', 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)
$settings = Read-LaneSettings (Join-Path $lane 'lane.md')

function New-Ad($id, $company, $uen, $onBehalf, $date) {
    [pscustomobject]@{ uuid = $id; title = 'Accounts Assistant'
        postedCompany = [pscustomobject]@{ name = $company; uen = $uen }
        hiringCompany = $null
        metadata = [pscustomobject]@{ isPostedOnBehalf = $onBehalf; newPostingDate = $date } }
}
$ads = @(
    (New-Ad 'ad-1' 'EXAMPLE TRADING PTE. LTD.' 'T00TEST5E' $false '2026-10-01'),
    (New-Ad 'ad-2' 'EXAMPLE RECRUITERS PTE. LTD.' 'T00TEST6F' $true '2026-10-02'))
$caller = { param($u, $b) if ($b) { [pscustomobject]@{ results = $ads } } else { $profiles[(Split-Path $u -Leaf)] } }
$profiles = @{ T00TEST5E = [pscustomobject]@{ uen = 'T00TEST5E'; name = 'EXAMPLE TRADING PTE. LTD.' }; T00TEST6F = [pscustomobject]@{ uen = 'T00TEST6F'; name = 'EXAMPLE RECRUITERS PTE. LTD.' } }
$raw = Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $caller -PauseSeconds 0
Assert-True (Test-Path $raw) 'ads saved to the raw folder'
$script:calls = 0
$counting = { param($u, $b) $script:calls++; [pscustomobject]@{ results = @() } }
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $counting -PauseSeconds 0 | Out-Null
Assert-Equal 0 $script:calls 'collected at most once a day'
$script:calls = 0; Remove-Item (Join-Path $lane 'raw/mcf/*') -Force
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller { param($u, $b) if ($b) { [pscustomobject]@{ results = $ads } } else { $script:calls++ } } -PauseSeconds 0 | Out-Null
Assert-Equal 0 $script:calls 'a company already looked up is read from the cache'

$acraSrc = Join-Path $lane 'acra.csv'
Set-Content $acraSrc -Encoding utf8 -Value @('uen,entity_name,uen_status_desc', 'T00TEST5E,EXAMPLE TRADING PTE. LTD.,Registered')
$cache = Join-Path $lane 'acra-live.csv'; Update-AcraCache -SourceCsv $acraSrc -CachePath $cache | Out-Null

$refresh = Join-Path $engine 'Invoke-Refresh.ps1'
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
$reg = @(Read-Register $lane)
Assert-Equal 1 $reg.Count 'agency ad with no named employer is not a company'
Assert-Equal 1 @(Get-UnresolvedAd $lane).Count 'agency ad waits in the unresolved list'
Assert-Equal 'qualified' $reg[0].status 'employer live in ACRA is qualified (no phone needed for this lane)'

& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-Equal 1 @(Get-Evidence $lane).Count 'same ad ID twice adds nothing'

$ads = @((New-Ad 'ad-3' 'EXAMPLE TRADING PTE. LTD.' 'T00TEST5E' $false '2026-10-20'))
Remove-Item (Join-Path $lane 'raw/mcf/*') -Force
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $caller -PauseSeconds 0 | Out-Null
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-Equal 2 @(Get-Evidence $lane).Count 'a new ad ID for a known company is a new signal'
Assert-Equal 1 @(Read-Register $lane).Count 'reposting does not add a second row'

# A recruiter ad that names its employer belongs to the employer.
$agencyAd = New-Ad 'ad-4' 'EXAMPLE RECRUITERS PTE. LTD.' 'T00TEST6F' $true '2026-10-21'
$agencyAd.hiringCompany = [pscustomobject]@{ name = 'EXAMPLE TRADING PTE. LTD.'; uen = 'T00TEST5E' }
$ads = @($agencyAd)
Remove-Item (Join-Path $lane 'raw/mcf/*') -Force
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $caller -PauseSeconds 0 | Out-Null
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-Equal 1 @(Read-Register $lane).Count 'recruiter with a named employer adds no recruiter row'
Assert-Equal 3 @(Get-Evidence $lane 'UEN:T00TEST5E').Count 'the ad counts for the hiring employer'

# An agency posting under its own name (industry code 78) is a company, marked as an agency; an employer's staff, industry and site come from its company record.
$own = New-Ad 'ad-5' 'EXAMPLE STAFFING PTE. LTD.' 'T00TEST7G' $false '2026-10-21'
$profiles = @{ T00TEST7G = [pscustomobject]@{ uen = 'T00TEST7G'; name = 'EXAMPLE STAFFING PTE. LTD.'; ssicCode2020 = '78104'; employeeCount = 500 }
    T00TEST5E = [pscustomobject]@{ uen = 'T00TEST5E'; name = 'EXAMPLE TRADING PTE. LTD.'; companyUrl = 'www.exampletrading.invalid' } }
$ads = @($own, $ads[0])
Remove-Item (Join-Path $lane 'raw/mcf*') -Recurse -Force
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $caller -PauseSeconds 0 | Out-Null
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload -Force | Out-Null
Assert-Equal 'yes' (Get-Company $lane 'UEN:T00TEST7G').agency 'an agency posting its own ad is marked as an agency'
Assert-True ((Get-Company $lane 'UEN:T00TEST7G').reasons -like '*more than 200 staff*') 'a company above the lane staff limit is left out'
Assert-Equal '' "$((Get-Company $lane 'UEN:T00TEST5E').agency)" 'a direct employer is not marked'
Assert-Equal 'www.exampletrading.invalid' (Get-Company $lane 'UEN:T00TEST5E').website 'the employer website comes from its company record'

# The runner names the employer of the earlier agency-only ad; the next refresh picks it up.
Resolve-UnresolvedAd $lane 'mcf|ad-2' 'UEN:T00TEST5E'
& $refresh -LaneDir $lane -AcraCache $cache -NoDownload | Out-Null
Assert-Equal 4 @(Get-Evidence $lane 'UEN:T00TEST5E').Count 'a named ad becomes evidence for that employer'

# An ad whose title matches the lane's exclude_titles is not evidence.
$ads = @((New-Ad 'ad-6' 'EXAMPLE TRADING PTE. LTD.' 'T00TEST5E' $false '2026-10-22'), (New-Ad 'ad-7' 'EXAMPLE TRADING PTE. LTD.' 'T00TEST5E' $false '2026-10-22'))
$ads[0].title = 'Sales Executive'; $ads[1].title = 'Account Assistant'
Remove-Item (Join-Path $lane 'raw/mcf/*') -Force
Save-MycareersfutureRaw -LaneDir $lane -Settings $settings -Caller $caller -PauseSeconds 0 | Out-Null
(Get-Content (Join-Path $lane 'lane.md')) -replace '^search_terms:.*', "`$0`nexclude_titles: sales, recruit" | Set-Content (Join-Path $lane 'lane.md') -Encoding utf8
$titles = @(Get-MycareersfutureEvidence -LaneDir $lane -Settings (Read-LaneSettings (Join-Path $lane 'lane.md'))).detail
Assert-Equal 'Account Assistant' ($titles -join ',') 'a sales title is dropped and an account title kept'
Remove-Item -Recurse -Force $lane
Complete-Test
