<#
.SYNOPSIS
    Picks the lane's daily target from qualified companies, or confirms the picks (creates their folders).
.DESCRIPTION
    Pick (default): ranks qualified companies by the lane's points rule and
    marks the top ones selected with a one-line reason. A company with no known
    website is not picked; it is listed in NeedsWebsite for the skill to look up,
    and -NoWebsiteKeys records the ones whose lookup found none.
    Confirm (-Confirm): companies in -Skip go back to qualified; every other
    selected company gets its prospect folder.
#>
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [switch]$Confirm,
    [string[]]$Skip = @(),
    [string[]]$NoWebsiteKeys = @()
)
$ErrorActionPreference = 'Stop'
# pwsh -File passes a list as one comma-joined string.
$Skip = @($Skip -split ',' | ForEach-Object Trim | Where-Object { $_ }); $NoWebsiteKeys = @($NoWebsiteKeys -split ',' | ForEach-Object Trim | Where-Object { $_ })
Import-Module (Join-Path $PSScriptRoot 'Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'LaneSettings.psm1') -Force
$settings = Read-LaneSettings (Join-Path $LaneDir 'lane.md')

if ($Confirm) {
    foreach ($k in $Skip) { Set-ProspectStatus $LaneDir $k 'qualified' -Actor runner -Reason 'skipped' }
    $made = @(); $existing = @()
    foreach ($r in Read-Register $LaneDir | Where-Object status -EQ 'selected') {
        # The key makes the folder name unique even when two companies share a name.
        $namePart = ("$($r.name)".ToLowerInvariant() -replace '\b(pte|ltd|private|limited)\b', '' -replace '[^a-z0-9]+', '-').Trim('-')
        $keyPart = ($r.key.Substring($r.key.IndexOf(':') + 1).ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
        $slug = if ($r.uen) { "$namePart-$keyPart".Trim('-') } elseif ($namePart) { $namePart } else { $keyPart }
        $dir = Join-Path $LaneDir "prospects/$slug"
        if (Test-Path $dir) { $existing += $dir; continue }
        New-Item -ItemType Directory -Force $dir | Out-Null
        $evRows = @(Get-Evidence $LaneDir $r.key)
        # Facts the refresh stored in evidence detail ("workhead CW01; registry email a@b; current name X").
        $details = @($evRows | ForEach-Object { "$($_.detail)" -split '; ' })
        $email = $details | ForEach-Object { if ($_ -match '^registry email (.+)$') { $Matches[1] } } | Select-Object -First 1
        $workheads = @($details | ForEach-Object { if ($_ -match '^workhead (.+)$') { $Matches[1] } } | Select-Object -Unique)
        $current = $details | ForEach-Object { if ($_ -match '^current name (.+)$') { $Matches[1] } } | Select-Object -First 1
        $facts = @(
            if ($email) { "- Registry email: $email" }
            if ($workheads) { "- Workheads: $($workheads -join ', ')" }
            if ($current) { "- Current company name: $current" })
        Set-Content (Join-Path $dir 'identity.md') -Encoding utf8 -Value (@(
            "# $($r.name)", '', "- UEN: $($r.uen)", "- Phone (from source): $($r.phone)", "- Website: $($r.website)",
            "- Digital presence: $(if ($r.digital) { $r.digital } else { 'not checked' })", "- Grade: $($r.grade)", "- Sources: $($r.sources)", "- Also in lanes: $($r.other_lanes)", "- Why picked: $($r.rank_reason)") + $facts)
        $ev = @($evRows | ForEach-Object { "- $($_.captured) $($_.source): $($_.detail) $($_.grade) $($_.licence)".TrimEnd() })
        Set-Content (Join-Path $dir 'evidence.md') -Encoding utf8 -Value (@("# Source evidence: $($r.name)", '') + $ev)
        $made += $dir
    }
    return [pscustomobject]@{ Folders = $made; Existing = $existing }
}

if ($NoWebsiteKeys) {
    foreach ($k in $NoWebsiteKeys) { Set-ProspectStatus $LaneDir $k 'not-qualified' -Actor engine -Reason 'no website' }
    return [pscustomobject]@{ Picked = @(); AlreadySelected = @(); NeedsWebsite = @() }
}

# Points: each factor in the lane's order; earlier factors matter more.
$evidenceByKey = @{}
foreach ($e in Get-Evidence $LaneDir) { if (-not $evidenceByKey.ContainsKey($e.key)) { $evidenceByKey[$e.key] = [Collections.Generic.List[object]]::new() }; $evidenceByKey[$e.key].Add($e) }
$grades = @($settings.grade_order)
function Get-Points($r) {
    $ev = @($evidenceByKey[$r.key] | Where-Object { $_ })
    foreach ($f in $settings.points) {
        switch ($f) {
            'datasets' { @($r.sources -split ';' | Where-Object { $_ }).Count }
            'grade' { $i = $grades.IndexOf($r.grade); if ($i -ge 0) { $grades.Count - $i } else { 0 } }
            'direct' { if ($r.agency) { 0 } else { 1 } }
            'repeat' { $ev.Count }
            'open_days' { $d = [datetime]::MinValue; $first = $ev | Where-Object { [datetime]::TryParse($_.captured, [ref]$d) } | Sort-Object captured | Select-Object -First 1; if ($first) { ((Get-Date) - [datetime]$first.captured).Days } else { 0 } }
            default { 0 }
        }
    }
}
function Get-Reason($r, $points) {
    $parts = for ($i = 0; $i -lt $settings.points.Count; $i++) { "$($settings.points[$i]) $($points[$i])" }
    (@($parts) + @(if ($r.grade) { "grade $($r.grade)" }) + @(if ($r.agency) { 'recruitment agency' })) -join ', '
}

$ranked = foreach ($r in Read-Register $LaneDir | Where-Object status -EQ 'qualified') {
    $p = @(Get-Points $r)
    [pscustomobject]@{ Row = $r; Points = $p; Sort = (($p | ForEach-Object { '{0:D6}' -f [int]$_ }) -join '.'); Skipped = [bool]$r.skipped }
}
$ranked = @($ranked | Sort-Object @{ Expression = 'Skipped' }, @{ Expression = 'Sort'; Descending = $true })

$needWebsite = 'website' -in $settings.require
$waiting = @(Read-Register $LaneDir | Where-Object status -EQ 'selected' | ForEach-Object key)
$open = $settings.daily_target
$picked = @(); $needsWebsite = @()
foreach ($c in $ranked) {
    if ($picked.Count -ge $open) { break }
    if ($needWebsite -and -not $c.Row.website) { if ($needsWebsite.Count -lt $open) { $needsWebsite += $c.Row.key }; continue }
    Update-Company $LaneDir $c.Row.key @{ rank_reason = (Get-Reason $c.Row $c.Points) }
    Set-ProspectStatus $LaneDir $c.Row.key 'selected' -Actor engine
    $picked += $c.Row.key
}
[pscustomobject]@{ Picked = $picked; AlreadySelected = $waiting; NeedsWebsite = $needsWebsite }
