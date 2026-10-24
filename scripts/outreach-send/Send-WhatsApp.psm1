# Sends one outbox WhatsApp exactly as written, through SendLog's checks and log (U3).
# Uses the user's own WAHA gateway (free, images included). An attachment goes as an image with the
# body as its caption, so the prospect gets one message. Tests pass their own -Caller.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function ConvertTo-ChatId([string]$Mobile) {
    $d = $Mobile -replace '[^\d]', ''
    if ($d -match '^[89]\d{7}$') { $d = "65$d" }
    if ($d -notmatch '^65[89]\d{7}$') { throw "Not a Singapore mobile: $Mobile" }
    "$d@c.us"
}

function Invoke-Waha {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][hashtable]$Body)
    $Body.session = Get-SendSetting WAHA_SESSION
    Invoke-RestMethod -Method Post -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + $Path) -TimeoutSec 60 `
        -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) } -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 4)
}

function Send-OutreachWhatsApp {
    # Returns the result: sent, failed or unknown. Throws without sending when a check refuses it.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$File,
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body }
    )
    $o = Read-Outbox $File
    $chat = ConvertTo-ChatId $o.To
    if ($o.Attachment) {
        $img = Join-Path (Split-Path $File -Parent) $o.Attachment
        if (-not (Test-Path -LiteralPath $img)) { throw "Attachment not found: $img" }
        $ext = [IO.Path]::GetExtension($img).TrimStart('.').ToLower() -replace '^jpg$', 'jpeg'
        $path = '/api/sendImage'
        $body = @{ chatId = $chat; caption = $o.Body; file = @{ mimetype = "image/$ext"; filename = (Split-Path $img -Leaf); data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($img)) } }
    } else {
        $path = '/api/sendText'
        $body = @{ chatId = $chat; text = $o.Body }
    }
    $account = try { Get-SendSetting WAHA_SESSION } catch { '' }
    Invoke-Send -LaneDir $LaneDir -Channel whatsapp -Key $Key -Folder $Folder -Recipient $o.To -File $File -Account $account -Sender { & $Caller $path $body | Out-Null }
}

Export-ModuleMember -Function Send-OutreachWhatsApp, ConvertTo-ChatId
