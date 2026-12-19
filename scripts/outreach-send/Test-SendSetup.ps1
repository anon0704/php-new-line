# Checks this machine is ready to send, channel by channel, without sending anything to a prospect (U6).
param([string]$WorkspaceDir)
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function Test-Setting([string[]]$Names) {
    $missing = foreach ($n in $Names) { try { Get-SendSetting $n | Out-Null } catch { $n } }
    if ($missing) { "missing $($missing -join ', ')" } else { '' }
}

$report = [ordered]@{}

$why = Test-Setting 'SENDER_NAME', 'SENDER_EMAIL', 'SENDER_SMTP_HOST', 'SENDER_SMTP_PORT', 'SENDER_SMTP_USER', 'SENDER_SMTP_PASSWORD'
if (-not $why) {
    $tcp = [Net.Sockets.TcpClient]::new()
    try { if (-not $tcp.ConnectAsync((Get-SendSetting SENDER_SMTP_HOST), [int](Get-SendSetting SENDER_SMTP_PORT)).Wait(10000)) { $why = 'mail server did not answer' } }
    catch { $why = "mail server: $($_.Exception.InnerException.Message)" } finally { $tcp.Dispose() }
}
$report.email = if ($why) { $why } else { 'ready' }

$why = Test-Setting 'WAHA_URL', 'WAHA_API_KEY', 'WAHA_SESSION'
if (-not $why) {
    try {
        $s = Invoke-RestMethod -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + "/api/sessions/$(Get-SendSetting WAHA_SESSION)") -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) } -TimeoutSec 10
        if ($s.status -ne 'WORKING') { $why = "WAHA session is $($s.status), not WORKING (scan the QR code)" }
    } catch { $why = "WAHA not reachable: $($_.Exception.Message)" }
}
$report.whatsapp = if ($why) { $why } else { 'ready' }

$why = Test-Setting 'TELEGRAM_BOT_TOKEN', 'TELEGRAM_CHAT_ID'
if (-not $why) {
    try { Invoke-RestMethod -Uri "https://api.telegram.org/bot$(Get-SendSetting TELEGRAM_BOT_TOKEN)/getMe" -TimeoutSec 10 | Out-Null }
    catch { $why = 'Telegram bot token was refused' }
}
$report.telegram = if ($why) { $why } else { 'ready' }

$why = Test-Setting 'OWNER_MOBILE'
$report.'morning report' = if ($why) { $why } else { 'ready' }

if (-not $WorkspaceDir) { try { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR } catch { } }
foreach ($lane in Get-ChildItem -LiteralPath (Join-Path "$WorkspaceDir" 'lanes') -Directory -ErrorAction SilentlyContinue) {
    $report["lane $($lane.Name)"] = if (Get-ReplyOwner $lane.FullName) { 'ready' } else { 'lane.md needs a reply_owner: line' }
}
Import-Module (Join-Path $PSScriptRoot '../reply-desk/Visit.psm1')
$report.'visit times' = try { $null = Get-VisitRule $WorkspaceDir; 'ready' } catch { $_.Exception.Message }
$report.'scheduled tasks' = if ((Get-ScheduledTask -TaskName 'Outreach due sends', 'Outreach timeout pings', 'Outreach morning report', 'Outreach reply desk' -ErrorAction SilentlyContinue).Count -eq 4) { 'ready' } else { 'not registered (run Register-SendTasks.ps1)' }
$why = 'outreach-send-watcher', 'linkedin-send-weekdays', 'reply-draft-compare' | Where-Object { -not (Test-Path (Join-Path $HOME ".claude/scheduled-tasks/$_/SKILL.md")) }
$report.'Claude app tasks' = if ($why) { "missing $($why -join ', ') (docs/setup.md step 3.10)" } else { 'ready' }

$report.GetEnumerator() | ForEach-Object { '{0,-24} {1}' -f $_.Key, $_.Value }
