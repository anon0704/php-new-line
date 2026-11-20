# Writes .local/status/outreach.json for the owner's ops dashboard: daily target, sends today, queued email and WhatsApp items, runway.
param([string]$WorkspaceDir, [string]$OutFile = (Join-Path $PSScriptRoot '..\..\.local\status\outreach.json'))
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$target = Get-DailyCap -WorkspaceDir $WorkspaceDir
$queue = Get-DayTotal -WorkspaceDir $WorkspaceDir -Depth
$runway = [math]::Round($queue / $target, 1)
New-Item -ItemType Directory -Force (Split-Path $OutFile) | Out-Null
[ordered]@{
    name = 'PHP new line outreach'; target = $target; progress = (Get-SentToday $WorkspaceDir); queue = $queue; runway_days = $runway
    state = $(if ($runway -ge 3) { 'green' } elseif ($runway -ge 1) { 'amber' } else { 'red' })
    written_at = [DateTimeOffset]::Now.ToString('o'); stale_after_hours = 26
} | ConvertTo-Json | Set-Content -LiteralPath $OutFile -Encoding utf8
