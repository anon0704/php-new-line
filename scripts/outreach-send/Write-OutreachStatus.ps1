# Writes .local/status/outreach.json for the owner's ops dashboard: daily target, sends today, queued email and WhatsApp items, runway.
param([string]$WorkspaceDir, [string]$OutFile = (Join-Path $PSScriptRoot '..\..\.local\status\outreach.json'))
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$f = Get-SendForecast -WorkspaceDir $WorkspaceDir
$target = $f.Cap; $queue = $f.Ready + $f.Later + $f.Waiting
$short = $f.Projected -lt $f.Cap
$runway = [math]::Round($queue / $target, 1)
New-Item -ItemType Directory -Force (Split-Path $OutFile) | Out-Null
[ordered]@{
    name = 'PHP new line outreach'; target = $target; progress = $f.Sent; queue = $queue; runway_days = $runway; projected = $f.Projected
    state = $(if ($short -or $runway -lt 1) { 'red' } elseif ($runway -ge 3) { 'green' } else { 'amber' })
    problem = $(if ($short) { "Today: $($f.Projected) of $($f.Cap) can go" })
    written_at = [DateTimeOffset]::Now.ToString('o'); stale_after_hours = 26
} | ConvertTo-Json | Set-Content -LiteralPath $OutFile -Encoding utf8
