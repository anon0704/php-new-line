<#
.SYNOPSIS
    Refreshes one lane when it is due: downloads its sources (unless -NoDownload), turns them
    into evidence, adds new companies, records new signals and runs the
    collection checks. Writes only through Register.psm1.
.EXAMPLE
    pwsh -NoProfile -File scripts/prospect-engine/Invoke-Refresh.ps1 -LaneDir "$env:WORKSPACE_DIR/lanes/bca-contractors" -AcraCache "$env:LOCALAPPDATA/prospect-engine/acra-live.csv"
#>
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [string]$AcraCache,
    [string[]]$OtherLaneDirs = @(),
    [switch]$NoDownload,
    [switch]$CheckDue,
    [switch]$Force
)
$ErrorActionPreference = 'Stop'
$OtherLaneDirs = @($OtherLaneDirs -split ',' | ForEach-Object Trim | Where-Object { $_ })
$here = $PSScriptRoot
Import-Module (Join-Path $here 'Register.psm1') -Force
Import-Module (Join-Path $here 'LaneSettings.psm1') -Force
Import-Module (Join-Path $here 'Acra.psm1') -Force
$started = Get-Date

$settings = Read-LaneSettings (Join-Path $LaneDir 'lane.md')

# Due when the last completed refresh (raw/last-refresh.txt, written at the end of a run) is
# refresh_days or more calendar days old. A lane refreshed before that file existed falls back
# to its newest download marker.
$doneFile = Join-Path $LaneDir 'raw/last-refresh.txt'
$last = if (Test-Path -LiteralPath $doneFile) { (Get-Item -LiteralPath $doneFile).LastWriteTime } else {
    Get-ChildItem -LiteralPath (Join-Path $LaneDir 'raw') -Recurse -File -Include '*.sha256', '*.json' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime | Select-Object -Last 1 | ForEach-Object LastWriteTime
}
# A date in the future (clock or restore error) counts as due.
$due = -not $last -or $last -gt (Get-Date) -or ((Get-Date).Date - $last.Date).Days -ge $settings.refresh_days
$status = [pscustomobject]@{
    Due = $due
    LastDownload = if ($last) { $last.ToString('yyyy-MM-dd') } else { '' }
    NextDue = if ($last) { $last.AddDays($settings.refresh_days).ToString('yyyy-MM-dd') } else { (Get-Date).ToString('yyyy-MM-dd') }
}
if ($CheckDue -or (-not $due -and -not $Force -and -not $NoDownload)) { return $status }
if (-not $AcraCache) { throw 'A refresh needs -AcraCache.' }
# Pin the fallback date before downloading, so a run that fails after its downloads stays due.
if (-not (Test-Path -LiteralPath $doneFile)) {
    New-Item -ItemType Directory -Force (Split-Path $doneFile) | Out-Null
    Set-Content -LiteralPath $doneFile -Value 'pre-record'
    (Get-Item -LiteralPath $doneFile).LastWriteTime = if ($last) { $last } else { [datetime]'2000-01-01' }
}
$collector = Get-ChildItem (Join-Path $here 'sources') -Filter '*.psm1' | Where-Object { $_.BaseName -ieq $settings.collector } | Select-Object -First 1
if (-not $collector) { throw "No collector '$($settings.collector)' in $here/sources." }
Import-Module $collector.FullName -Force

if (-not $NoDownload) { & (Get-Command "Save-$($settings.collector)Raw") -LaneDir $LaneDir -Settings $settings }

$acra = Import-AcraIndex $AcraCache
$evidence = @(& (Get-Command "Get-$($settings.collector)Evidence") -LaneDir $LaneDir -Settings $settings)
$seenIds = @{}; foreach ($e in Get-Evidence $LaneDir) { $seenIds[$e.record_id] = $true }
$merged = Get-MergedInto $LaneDir
# Ads whose employer the runner has named come back in as evidence for that company.
foreach ($ad in Get-Content -ErrorAction SilentlyContinue -LiteralPath (Get-LaneFiles $LaneDir).Unresolved | ConvertFrom-Csv | Where-Object resolved_key) {
    if ($seenIds.ContainsKey($ad.record_id)) { continue }
    $isUen = $ad.resolved_key -like 'UEN:*'
    $uenPart = if ($isUen) { $ad.resolved_key.Substring(4) } else { '' }
    $namePart = if ($isUen) { $acra.ByUen[$uenPart] } else { $ad.resolved_key.Substring(5) }
    $evidence += [pscustomobject]@{ uen = $uenPart; name = $namePart; source = 'named-by-runner'; record_id = $ad.record_id; phone = ''; website = ''; grade = ''; detail = $ad.title; posted_by = $ad.posted_by; captured = $ad.captured; licence = '' }
}
$counts = @{ records = $evidence.Count; added = 0; new_signals = 0; unresolved = 0 }
$newSignalKeys = @{}

Start-RegisterBatch $LaneDir
try {
foreach ($e in $evidence) {
    if (-not $e.uen -and -not $e.name) {
        Add-UnresolvedAd $LaneDir ([pscustomobject]@{ record_id = $e.record_id; posted_by = $e.posted_by; title = $e.detail; captured = $e.captured; resolved_key = '' })
        $counts.unresolved++; continue
    }
    $uen = $e.uen
    if (-not $uen) { $found = @(Find-AcraUen $acra $e.name); if ($found.Count -eq 1) { $uen = $found[0] } }
    $nameKey = 'NAME:' + (ConvertTo-CleanName $e.name)
    $key = if ($uen) { "UEN:$uen" } else { $nameKey }
    if ($merged.ContainsKey($key)) { $key = $merged[$key] }
    $row = Get-Company $LaneDir $key
    if (-not $row) {
        Add-Company $LaneDir @{ key = $key; uen = $uen; name = $e.name; phone = $e.phone; website = $e.website; grade = $e.grade; sources = $e.source }
        $counts.added++
    }
    # A company first found by name becomes one row under its UEN, but only when exactly one
    # live company has that name; otherwise both rows stay for the runner to decide.
    $nameMatches = @(if ($uen -and (Get-Company $LaneDir $nameKey)) { Find-AcraUen $acra $e.name })
    if ($nameMatches.Count -eq 1 -and $nameMatches[0] -eq $uen -and $nameKey -ne $key) {
        Merge-Company $LaneDir $key $nameKey
        $merged[$nameKey] = $key
    }
    $isNew = -not $seenIds.ContainsKey($e.record_id)   # a changed grade is a new record id
    $fields = @{ last_seen = (Get-Date).ToString('yyyy-MM-dd') }
    if ($isNew -and $e.grade) { $fields.grade = $e.grade }
    if ($e.phone -and -not ($row -and $row.phone)) { $fields.phone = $e.phone }
    if ($e.website -and -not ($row -and $row.website)) { $fields.website = $e.website }
    if ($e.PSObject.Properties['agency'] -and $e.agency) { $fields.agency = $e.agency }
    if ($e.PSObject.Properties['staff'] -and $e.staff) { $fields.staff = $e.staff }
    if ($isNew) {
        # ACRA's current name is kept when the source names the company differently.
        $acraName = if ($uen) { $acra.ByUen[$uen] } else { '' }
        $detail = if ($acraName -and (ConvertTo-CleanName $acraName) -ne (ConvertTo-CleanName $e.name)) { (@($e.detail) + "fact Current company name: $acraName" | Where-Object { $_ }) -join '; ' } else { $e.detail }
        Add-Evidence $LaneDir ([pscustomobject]@{ key = $key; record_id = $e.record_id; source = $e.source; captured = $e.captured; grade = $e.grade; detail = $detail; licence = $e.licence })
        $seenIds[$e.record_id] = $true
        $current = Get-Company $LaneDir $key
        $fields.sources = (@($current.sources -split ';') + $e.source | Where-Object { $_ } | Select-Object -Unique) -join ';'
        if ($row) { $fields.skipped = ''; $counts.new_signals++; $newSignalKeys[$key] = $true }
    }
    Update-Company $LaneDir $key $fields
}

# Overlap with other lanes: confirmed UEN, else exact name.
$otherByUen = @{}; $otherByName = @{}
foreach ($d in $OtherLaneDirs) {
    $laneName = Split-Path $d -Leaf
    foreach ($o in Read-Register $d) {
        if ($o.uen) { $otherByUen[$o.uen] = @($otherByUen[$o.uen]) + $laneName }
        $n = ConvertTo-CleanName $o.name
        if ($n) { $otherByName[$n] = @($otherByName[$n]) + $laneName }
    }
}

# Collection checks, for companies not yet picked.
$needPhone = 'phone' -in $settings.require
foreach ($r in Read-Register $LaneDir) {
    $lanes = @(@(if ($r.uen) { $otherByUen[$r.uen] }) + @($otherByName[(ConvertTo-CleanName $r.name)]) | Where-Object { $_ } | Select-Object -Unique)
    if (($lanes -join ';') -ne $r.other_lanes) { Update-Company $LaneDir $r.key @{ other_lanes = ($lanes -join ';') } }
    if ($r.status -notin 'found', 'qualified', 'not-qualified' -or $r.reasons -match '^(excluded:|not owner-led)') { continue }
    $fails = @()
    if (-not $r.uen) { $fails += 'UEN not confirmed' } elseif (-not (Test-AcraLive $acra $r.uen)) { $fails += 'not live in ACRA' }
    if ($needPhone -and -not $r.phone) { $fails += 'no phone' }
    if ($settings.max_staff -and "$($r.staff)" -match '^\d+$' -and [int]$r.staff -gt [int]$settings.max_staff) { $fails += "more than $($settings.max_staff) staff" }
    # A website failure is checked again only after a new signal (at selection).
    $websiteHold = $r.reasons -like '*no website*' -and -not $newSignalKeys.ContainsKey($r.key)
    $reason = $fails -join '; '
    if ($fails -and $r.status -eq 'not-qualified') {
        if ($r.reasons -ne $reason) { Update-Company $LaneDir $r.key @{ reasons = $reason } }
    }
    elseif ($fails) { Set-ProspectStatus $LaneDir $r.key 'not-qualified' -Actor engine -Reason $reason }
    elseif ($r.status -eq 'found' -or ($r.status -eq 'not-qualified' -and -not $websiteHold)) {
        Set-ProspectStatus $LaneDir $r.key 'qualified' -Actor engine
    }
}
}
catch { Stop-RegisterBatch; throw }
Complete-RegisterBatch

$counts.seconds = [int]((Get-Date) - $started).TotalSeconds
$counts.model_items = 0
[pscustomobject]$counts | Export-Csv -LiteralPath (Join-Path $LaneDir 'run-telemetry.csv') -Append -NoTypeInformation -Encoding utf8
# A rerun on old downloads (-NoDownload) collects nothing new, so it does not reset the cadence.
if (-not $NoDownload) { Set-Content -LiteralPath $doneFile -Value (Get-Date).ToString('yyyy-MM-dd HH:mm') }
$counts.Due = $true
[pscustomobject]$counts
