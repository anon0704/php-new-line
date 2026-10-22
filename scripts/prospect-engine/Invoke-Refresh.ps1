<#
.SYNOPSIS
    Refreshes one lane: downloads its sources (unless -NoDownload), turns them
    into evidence, adds new companies, records new signals and runs the
    collection checks. Writes only through Register.psm1.
.EXAMPLE
    pwsh -NoProfile -File scripts/prospect-engine/Invoke-Refresh.ps1 -LaneDir "$env:WORKSPACE_DIR/lanes/bca-contractors" -AcraCache "$env:LOCALAPPDATA/prospect-engine/acra-live.csv"
#>
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [Parameter(Mandatory)][string]$AcraCache,
    [string[]]$OtherLaneDirs = @(),
    [switch]$NoDownload
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
Import-Module (Join-Path $here 'Register.psm1') -Force
Import-Module (Join-Path $here 'LaneSettings.psm1') -Force
Import-Module (Join-Path $here 'Acra.psm1') -Force
$started = Get-Date

$settings = Read-LaneSettings (Join-Path $LaneDir 'lane.md')
$collector = Get-ChildItem (Join-Path $here 'sources') -Filter '*.psm1' | Where-Object { $_.BaseName -ieq $settings.collector } | Select-Object -First 1
if (-not $collector) { throw "No collector '$($settings.collector)' in $here/sources." }
Import-Module $collector.FullName -Force

if (-not $NoDownload) {
    Import-Module (Join-Path $here 'sources/DataGovSg.psm1') -Force
    $collectorDownload = Get-Command "Save-$($settings.collector)Raw" -ErrorAction SilentlyContinue
    if ($collectorDownload) { & $collectorDownload -LaneDir $LaneDir -Settings $settings }
    else {
        foreach ($entry in $settings.sources) {
            $name, $id = $entry -split '=', 2
            Save-DataGovDataset -DatasetId $id.Trim() -DatasetName $name.Trim() -OutDir (Join-Path $LaneDir "raw/$($name.Trim())") | Out-Null
        }
    }
}

$acra = Import-AcraIndex $AcraCache
$evidence = @(& (Get-Command "Get-$($settings.collector)Evidence") -LaneDir $LaneDir -Settings $settings)
$seenIds = @{}; foreach ($e in Get-Evidence $LaneDir) { $seenIds[$e.record_id] = $true }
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
    $key = if ($uen) { "UEN:$uen" } else { 'NAME:' + (ConvertTo-CleanName $e.name) }
    $row = Get-Company $LaneDir $key
    if (-not $row) {
        Add-Company $LaneDir @{ key = $key; uen = $uen; name = $e.name; phone = $e.phone; website = $e.website; grade = $e.grade; sources = $e.source }
        $counts.added++
    }
    $isNew = -not $seenIds.ContainsKey($e.record_id)
    $fields = @{ last_seen = (Get-Date).ToString('yyyy-MM-dd') }
    if ($row -and $e.grade -and $e.grade -ne $row.grade) { $fields.grade = $e.grade; $isNew = $true }
    if ($e.phone -and -not ($row -and $row.phone)) { $fields.phone = $e.phone }
    if ($e.website -and -not ($row -and $row.website)) { $fields.website = $e.website }
    if ($isNew) {
        Add-Evidence $LaneDir ([pscustomobject]@{ key = $key; record_id = $e.record_id; source = $e.source; captured = $e.captured; grade = $e.grade; detail = $e.detail; licence = $e.licence })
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
    if ($r.status -notin 'found', 'qualified', 'not-qualified') { continue }
    $fails = @()
    if (-not $r.uen) { $fails += 'UEN not confirmed' } elseif (-not (Test-AcraLive $acra $r.uen)) { $fails += 'not live in ACRA' }
    if ($needPhone -and -not $r.phone) { $fails += 'no phone' }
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
[pscustomobject]$counts
