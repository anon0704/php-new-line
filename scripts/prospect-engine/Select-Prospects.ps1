<#
.SYNOPSIS
    Picks the lane's daily target from qualified companies, or confirms the picks (creates their folders).
.DESCRIPTION
    Pick (default): marks qualified companies selected, oldest first seen
    first, logging each one's pick order. A company with no known
    website is not picked; it is listed in NeedsWebsite for the skill to look up,
    and -NoWebsiteKeys records the ones whose lookup found none.
    Confirm (-Confirm): companies in -Skip go back to qualified; every other
    selected company gets its prospect folder, except one whose live website
    is not yet confirmed (listed in Unchecked).
#>
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [switch]$Confirm,
    [int]$Count = 0, [string[]]$Keys = @(), [string[]]$Skip = @(), # Count overrides the daily target; Keys hand-picks qualified companies.
    [string[]]$NoWebsiteKeys = @()
)
$ErrorActionPreference = 'Stop'
# pwsh -File passes a list as one comma-joined string.
$Skip = @($Skip -split ',' | ForEach-Object Trim | Where-Object { $_ }); $Keys = @($Keys -split ',' | ForEach-Object Trim | Where-Object { $_ }); $NoWebsiteKeys = @($NoWebsiteKeys -split ',' | ForEach-Object Trim | Where-Object { $_ })
Import-Module (Join-Path $PSScriptRoot 'Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'LaneSettings.psm1') -Force
$settings = Read-LaneSettings (Join-Path $LaneDir 'lane.md')

if ($Confirm) {
    foreach ($k in $Skip) { Set-ProspectStatus $LaneDir $k 'qualified' -Actor runner -Reason 'skipped' }
    $made = @(); $existing = @(); $unchecked = @(Get-UncheckedPicks $LaneDir | ForEach-Object Key)
    foreach ($r in Read-Register $LaneDir | Where-Object { $_.status -eq 'selected' -and $_.key -notin $unchecked }) {
        $slug = Get-ProspectSlug $r
        $dir = Join-Path $LaneDir "prospects/$slug"
        if (Test-Path $dir) { $existing += $dir; continue }
        New-Item -ItemType Directory -Force $dir | Out-Null
        $evRows = @(Get-Evidence $LaneDir $r.key)
        # Labelled facts the sources stored in evidence detail ("fact <Label>: <value>"), one bullet per label.
        $labelled = [ordered]@{}
        foreach ($m in @($evRows | ForEach-Object { [regex]::Matches("$($_.detail)", '(?:^|; )fact ([^:;]+): (.+?)(?=; fact [^:;]+: |$)') })) {
            $label = $m.Groups[1].Value; $value = $m.Groups[2].Value
            if (-not $labelled.Contains($label)) { $labelled[$label] = [Collections.Generic.List[string]]::new() }
            if (-not $labelled[$label].Contains($value)) { $labelled[$label].Add($value) }
        }
        $facts = @(foreach ($l in $labelled.Keys) { "- ${l}: $($labelled[$l] -join ', ')" })
        Set-Content (Join-Path $dir 'identity.md') -Encoding utf8 -Value (@(
            "# $($r.name)", '', "- UEN: $($r.uen)", "- Phone (from source): $($r.phone)", "- Website: $($r.website)",
            "- Grade: $($r.grade)", "- Sources: $($r.sources)", "- Also in lanes: $($r.other_lanes)") + $facts)
        $ev = @($evRows | ForEach-Object { "- $($_.captured) $($_.source): $($_.detail) $($_.grade) $($_.licence)".TrimEnd() })
        Set-Content (Join-Path $dir 'evidence.md') -Encoding utf8 -Value (@("# Source evidence: $($r.name)", '') + $ev)
        $made += $dir
    }
    return [pscustomobject]@{ Folders = $made; Existing = $existing; Unchecked = $unchecked }
}

if ($NoWebsiteKeys) {
    foreach ($k in $NoWebsiteKeys) { Set-ProspectStatus $LaneDir $k 'not-qualified' -Actor engine -Reason 'no website' }
    return [pscustomobject]@{ Picked = @(); AlreadySelected = @(); NeedsWebsite = @() }
}

$candidates = @(Read-Register $LaneDir | Where-Object status -EQ 'qualified' | Sort-Object { [bool]$_.skipped }, first_seen, key)
if ($Keys) { $candidates = @($candidates | Where-Object key -In $Keys) }; $needWebsite = 'website' -in $settings.require -and -not $Keys
$waiting = @(Read-Register $LaneDir | Where-Object status -EQ 'selected' | ForEach-Object key)
$open = if ($Keys) { $Keys.Count } elseif ($Count) { $Count } else { $settings.daily_target }
$picked = @(); $needsWebsite = @()
foreach ($c in $candidates) {
    if ($picked.Count -ge $open) { break }
    if ($needWebsite -and -not $c.website) { if ($needsWebsite.Count -lt $open) { $needsWebsite += $c.key }; continue }
    Set-ProspectStatus $LaneDir $c.key 'selected' -Actor engine -Reason "rank $($picked.Count + 1)"
    $picked += $c.key
}
[pscustomobject]@{ Picked = $picked; AlreadySelected = $waiting; NeedsWebsite = $needsWebsite }
