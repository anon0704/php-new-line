# Is today on track? Prints the forecast and every problem found, and writes them to .local/status/watch.json. Sends and changes
# nothing. Exit code 1 when there is a problem to debug. Run by the send watcher through the day.
param([string]$WorkspaceDir, [datetime]$Now, [string]$OutFile = (Join-Path $PSScriptRoot '..\..\.local\status\watch.json'))
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Now) { $Now = Get-SgNow }
$f = Get-SendForecast -WorkspaceDir $WorkspaceDir -Now $Now
$open = Test-SendWindowOpen $Now
$hours = $Now.TimeOfDay.TotalHours - 8
$problems = @(
    if (Test-Path -LiteralPath (Join-Path $WorkspaceDir 'send-stop')) { 'sending is stopped by the send-stop file (the owner''s switch: report it, do not remove it)' }
    if ($open -and $hours -gt 0.5) {
        $stamp = Join-Path $WorkspaceDir 'last-run'
        $last = if (Test-Path -LiteralPath $stamp) { [datetime](Get-Content -LiteralPath $stamp -Raw).Trim() }
        if (-not $last -or ($Now - $last).TotalMinutes -gt 25) { "the sender has not run since $last" }
    }
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($o in @(Get-OpenSends $lane.FullName)) { "unresolved $($o.Channel) send: $($lane.Name) $($o.Key) since $($o.Time)" }
    }
    if ($open -and $f.Projected -lt $f.Cap) { "today can reach only $($f.Projected) of $($f.Cap)" }
    $expected = [int][Math]::Floor($f.Cap * [Math]::Min(1.0, [Math]::Max(0.0, $hours / 12)))
    if ($expected -ge 5 -and $f.Sent -lt 0.7 * $expected) { "behind pace: $($f.Sent) sent, about $expected expected by now" }
    foreach ($h in $f.Held | Where-Object { $_.Why -like 'refused:*' -and $_.Why -notlike '*do-not-contact*' }) { "$($h.Lane) $($h.Key) $($h.Channel) $($h.Why)" }
    if ($f.Queued -lt 2 * $f.Cap) { "the queue holds under two days: $($f.Queued) places (is the chain loop running?)" }
)
$held = [ordered]@{}; foreach ($g in $f.Held | Group-Object { $_.Why -replace ':.*' }) { $held[$g.Name] = $g.Count }
$report = [ordered]@{
    checked_at = $Now.ToString('s'); cap = $f.Cap; sent = $f.Sent; projected = $f.Projected; ready = $f.Ready; later = $f.Later
    waiting = $f.Waiting; held = $held; problems = $problems
}
New-Item -ItemType Directory -Force (Split-Path $OutFile) | Out-Null
$report | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $OutFile -Encoding utf8
$report | ConvertTo-Json -Depth 4
exit [int][bool]$problems.Count
