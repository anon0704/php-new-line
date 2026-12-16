# Reads a lane's settings from the fenced prospect-collection block in its
# lane.md. The owner edits that block as plain "key: value" lines; list values
# are comma-separated.

# 'approved' records the owner's approval of the block (for example '2026-10-23 Letitia'); a lane without it does not run.
$script:Required = @('collector', 'sources', 'refresh_days', 'daily_target', 'meeting_target', 'approved')
$script:ListKeys = @('sources', 'points', 'grade_order', 'search_terms', 'require', 'exclude', 'exclude_titles')

function Read-LaneSettings {
    param([Parameter(Mandatory)][string]$LaneMd)
    if (-not (Test-Path -LiteralPath $LaneMd)) { throw "Lane file not found: $LaneMd" }
    $lines = Get-Content -LiteralPath $LaneMd -Encoding utf8
    $start = [array]::FindIndex([string[]]$lines, [Predicate[string]] { param($l) $l.Trim() -eq '```prospect-collection' })
    if ($start -lt 0) { throw "No prospect-collection block in $LaneMd. Add it under the 'Prospect collection' section." }
    $settings = @{}
    for ($i = $start + 1; $i -lt $lines.Count -and $lines[$i].Trim() -ne '```'; $i++) {
        $line = $lines[$i].Trim()
        if (-not $line -or $line.StartsWith('#')) { continue }
        $at = $line.IndexOf(':')
        if ($at -lt 1) { throw "Cannot read line '$line' in $LaneMd; expected 'key: value'." }
        $key = $line.Substring(0, $at).Trim().ToLowerInvariant()
        $value = $line.Substring($at + 1).Trim()
        $settings[$key] = if ($key -in $script:ListKeys) { @($value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) } else { $value }
    }
    foreach ($k in $script:Required) {
        if (-not $settings.ContainsKey($k) -or -not $settings[$k]) { throw "Setting '$k' is missing from the prospect-collection block in $LaneMd." }
    }
    foreach ($k in 'refresh_days', 'daily_target', 'meeting_target') {
        $n = 0
        if (-not [int]::TryParse($settings[$k], [ref]$n) -or $n -lt 0) { throw "Setting '$k' in $LaneMd must be a whole number." }
        $settings[$k] = $n
    }
    if (-not $settings.ContainsKey('require')) { $settings['require'] = @() }
    [pscustomobject]$settings
}

Export-ModuleMember -Function Read-LaneSettings
