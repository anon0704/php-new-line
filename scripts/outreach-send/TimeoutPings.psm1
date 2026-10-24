# One Telegram message per hour, 9:00 to midnight Singapore time, while any send's result is unknown (U5, R11).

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
    $open = foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        Get-OpenSends $lane.FullName | ForEach-Object { "- $($lane.Name): $($_.Folder) ($($_.Channel)), since $($_.Time)" }
    }
    if (-not $open) { return }
    $text = "Outreach: $(@($open).Count) send(s) with an unknown result. That channel is stopped until you say whether each went.`n" + ($open -join "`n")
    & $Caller $text
    $text
}

Export-ModuleMember -Function Send-TimeoutPings
