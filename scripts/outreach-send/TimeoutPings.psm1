# Hourly Telegram messages, 9:00 to midnight Singapore time: a send with an unknown result, a silent reply desk, a missing workspace drive, lane reminders.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function Send-TelegramText([string]$Text) {
    $uri = "https://api.telegram.org/bot$(Get-SendSetting TELEGRAM_BOT_TOKEN)/sendMessage"
    Invoke-RestMethod -Method Post -Uri $uri -TimeoutSec 30 -Body @{ chat_id = (Get-SendSetting TELEGRAM_CHAT_ID); text = $Text } | Out-Null
}

function Send-TimeoutPings {
    # Returns the message it sent, or nothing.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [scriptblock]$Caller = { param($t) Send-TelegramText $t }
    )
    if ($Now.Hour -lt 9) { return }
    if (-not (Test-Path -LiteralPath $WorkspaceDir)) { & $Caller 'Outreach: the workspace drive is not available on the PC, so nothing is sent or answered. Open Google Drive on the PC and sign in.'; return }
    # The reply desk watches itself; this is the one fault it cannot report: not finishing a run, or not able to read WhatsApp.
    $read = Join-Path $WorkspaceDir 'reply-desk-last-run'; $end = Join-Path $WorkspaceDir 'reply-watch.json'
    $last = @(if (Test-Path -LiteralPath $read) { [DateTimeOffset]::FromUnixTimeSeconds([long](Get-Content -LiteralPath $read -Raw)).ToOffset([timespan]::FromHours(8)).DateTime }
        if (Test-Path -LiteralPath $end) { (Get-Item -LiteralPath $end).LastWriteTimeUtc.AddHours(8) })
    if ($last | Where-Object { $_ -lt $Now.AddMinutes(-30) }) {
        & $Caller 'Outreach: the reply desk has not completed a run for over 30 minutes, so replies are not being answered. If WhatsApp is reported down, fix that first; otherwise open Claude and say: debug the reply desk.'
    }
    # A lane.md line `reminder: YYYY-MM-DD <text>` is sent once, on or after its date; a stamp file marks it sent.
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $md = Join-Path $lane.FullName 'lane.md'
        if (-not (Test-Path -LiteralPath $md)) { continue }
        foreach ($line in Get-Content -LiteralPath $md) {
            if ($line -notmatch '^\s*reminder:\s*(\d{4}-\d{2}-\d{2})\s+(.+?)\s*$') { continue }
            $stamp = Join-Path $WorkspaceDir "reminder-sent-$($lane.Name)-$($Matches[1])"
            if ($Now.ToString('yyyy-MM-dd') -lt $Matches[1] -or (Test-Path -LiteralPath $stamp)) { continue }
            & $Caller $Matches[2]
            Set-Content -LiteralPath $stamp -Value $Now.ToString('s') -Encoding utf8
        }
    }
    $open = foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        Get-OpenSends $lane.FullName | ForEach-Object { "- $($lane.Name): $($_.Folder) ($($_.Channel)), since $($_.Time)" }
    }
    if (-not $open) { return }
    $text = "Outreach: $(@($open).Count) send(s) with an unknown result. That channel is stopped until you say whether each went.`n" + ($open -join "`n")
    & $Caller $text
    $text
}

function Send-WatchAlert {
    # One Telegram message when the day's problems change, and again every 4 hours while they last. Plain topics and counts only:
    # never a company, number, address or path. Returns the message it sent, or nothing.
    param(
        [Parameter(Mandatory)]$Report, [Parameter(Mandatory)][string]$StateFile, [datetime]$Now = (Get-SgNow),
        [scriptblock]$Caller = { param($t) Send-TelegramText $t }
    )
    $topics = @(@($Report.problems) | ForEach-Object {
        switch -Regex ($_) {
            '^WhatsApp is logged out' { 'WhatsApp is logged out: scan the QR code on the gateway dashboard' }
            '^sending is stopped' { 'sending is stopped by the send-stop file' }
            '^the sender has not run' { 'the sender has not run for over 25 minutes' }
            '^unresolved' { 'a send with an unknown result is holding its channel' }
            '^today can reach' { 'today cannot reach the cap' }
            '^behind pace' { 'sends are behind pace' }
            '^the refill loop' { 'the refill loop is not running' }
            '^the queue holds' { 'the queue holds under two days' }
            default { 'rows are refused for pack faults' }
        }
    } | Select-Object -Unique)
    $sig = $topics -join '|'
    $state = try { if (Test-Path -LiteralPath $StateFile) { Get-Content -LiteralPath $StateFile -Raw | ConvertFrom-Json } } catch { }   # a damaged state file sends again
    New-Item -ItemType Directory -Force (Split-Path $StateFile) | Out-Null
    if (-not $topics) { @{ signature = ''; at = $Now.ToString('s') } | ConvertTo-Json | Set-Content -LiteralPath $StateFile -Encoding utf8; return }
    if ($state -and $state.signature -eq $sig -and ($Now - [datetime]$state.at).TotalHours -lt 4) { return }
    $text = "Outreach $($Now.ToString('HH:mm')): $($Report.sent) of $($Report.cap) sent, $($Report.projected) can go today.`n" + (($topics | ForEach-Object { "- $_" }) -join "`n")
    & $Caller $text
    @{ signature = $sig; at = $Now.ToString('s') } | ConvertTo-Json | Set-Content -LiteralPath $StateFile -Encoding utf8
    $text
}

Export-ModuleMember -Function Send-TelegramText, Send-TimeoutPings, Send-WatchAlert
