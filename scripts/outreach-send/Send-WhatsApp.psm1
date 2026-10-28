# Sends one outbox WhatsApp exactly as written, through SendLog's checks and log (U3).
# Uses the user's own WAHA gateway (free, images included). A message with an attachment goes as an image
# with the body as its caption. A prospect has one or more messages. Tests pass their own -Caller.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function ConvertTo-ChatId([string]$Mobile) {
    $d = $Mobile -replace '[^\d]', ''
    if ($d -match '^[89]\d{7}$') { $d = "65$d" }
    if ($d -notmatch '^65[89]\d{7}$') { throw "Not a Singapore mobile: $Mobile" }
    "$d@c.us"
}

function Invoke-Waha {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][hashtable]$Body, [int]$TimeoutSec = 60)
    $Body.session = Get-SendSetting WAHA_SESSION
    Invoke-RestMethod -Method Post -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + $Path) -TimeoutSec $TimeoutSec `
        -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) } -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 4)
}

function Get-WhatsAppMessages([string]$File) {
    # A prospect's WhatsApp messages in send order: the outbox file, then '<name>-2<ext>', '<name>-3<ext>'... up to the first gap.
    $all = @($File); $n = 2
    while (Test-Path -LiteralPath ($f = Join-Path (Split-Path $File -Parent) ([IO.Path]::GetFileNameWithoutExtension($File) + "-$n" + [IO.Path]::GetExtension($File)))) { $all += $f; $n++ }
    $all
}

function Get-UnsentWhatsApp([string]$LaneDir, [string]$Key, [string]$File) {
    # The prospect's messages whose latest log row is not 'sent'.
    @(Get-WhatsAppMessages $File | Where-Object { (Get-LastSend $LaneDir whatsapp $Key $_).result -ne 'sent' })
}

function Get-WahaRequest([string]$File) {
    $o = Read-Outbox $File
    $chat = ConvertTo-ChatId $o.To
    if ($o.Attachment) {
        $img = $o.Attachment
        if (-not (Test-Path -LiteralPath $img)) { throw "Attachment not found: $img" }
        $ext = [IO.Path]::GetExtension($img).TrimStart('.').ToLower() -replace '^jpg$', 'jpeg'
        $body = @{ chatId = $chat; caption = $o.Body; file = @{ mimetype = "image/$ext"; filename = (Split-Path $img -Leaf); data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($img)) } }
        [pscustomobject]@{ To = $o.To; Path = '/api/sendImage'; Body = $body }
    } else {
        [pscustomobject]@{ To = $o.To; Path = '/api/sendText'; Body = @{ chatId = $chat; text = $o.Body } }
    }
}

function Send-OutreachWhatsApp {
    # Returns the result: sent, failed or unknown. Throws without sending when a check refuses it.
    # Sends each unsent message in order, a few seconds apart; every message is checked before the first goes,
    # so message 1 never goes alone because message 2 could not. Stops after a message that is not sent.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$File,
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body },
        [int]$PauseSeconds = 4
    )
    $todo = @(Get-UnsentWhatsApp $LaneDir $Key $File)
    if (-not $todo.Count) { throw "Not sent: already sent on whatsapp." }
    $requests = foreach ($f in $todo) {
        $q = Get-WahaRequest $f
        $why = Test-Sendable -LaneDir $LaneDir -Channel whatsapp -Key $Key -Folder $Folder -Recipient $q.To -File $f -Count $todo.Count
        if ($why) { throw "Not sent: $why." }
        $q | Add-Member File $f -PassThru
    }
    $account = try { Get-SendSetting WAHA_SESSION } catch { '' }
    $result = 'sent'; $n = 0
    foreach ($q in $requests) {
        if ($n++) { Start-Sleep -Seconds $PauseSeconds }
        $result = Invoke-Send -LaneDir $LaneDir -Channel whatsapp -Key $Key -Folder $Folder -Recipient $q.To -File $q.File -Account $account -Count ($requests.Count - $n + 1) -Sender { & $Caller $q.Path $q.Body | Out-Null }
        if ($result -ne 'sent') { break }
    }
    $result
}

Export-ModuleMember -Function Send-OutreachWhatsApp, ConvertTo-ChatId, Get-WhatsAppMessages, Get-UnsentWhatsApp, Invoke-Waha
