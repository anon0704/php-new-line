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

function ConvertTo-ChatTarget([string]$To) {
    # A WhatsApp group id as it is, else a Singapore mobile as a chat id. Report and notice chats only; recipients stay mobile-only.
    if ($To -match '^[\d-]+@g\.us$') { $To } else { ConvertTo-ChatId $To }
}

function Invoke-Waha {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][hashtable]$Body, [int]$TimeoutSec = 180)
    $Body.session = Get-SendSetting WAHA_SESSION
    Invoke-RestMethod -Method Post -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + $Path) -TimeoutSec $TimeoutSec `
        -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) } -ContentType 'application/json' -Body ($Body | ConvertTo-Json -Depth 4)
}

function Invoke-WahaGet {
    param([Parameter(Mandatory)][string]$Path, [hashtable]$Query = @{}, [int]$TimeoutSec = 20)
    $qs = ($Query.GetEnumerator() | ForEach-Object { "$($_.Key)=$([uri]::EscapeDataString([string]$_.Value))" }) -join '&'
    Invoke-RestMethod -Method Get -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + $Path + $(if ($qs) { "?$qs" })) -TimeoutSec $TimeoutSec `
        -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) }
}

function Invoke-WahaDelete {
    # Deletes one message of ours; MessageId is WAHA's full serialized id (true_<chat>_<id>[_<participant>]).
    param([Parameter(Mandatory)][string]$ChatId, [Parameter(Mandatory)][string]$MessageId, [int]$TimeoutSec = 20)
    $path = "/api/$(Get-SendSetting WAHA_SESSION)/chats/$([uri]::EscapeDataString($ChatId))/messages/$([uri]::EscapeDataString($MessageId))"
    Invoke-RestMethod -Method Delete -Uri ((Get-SendSetting WAHA_URL).TrimEnd('/') + $path) -TimeoutSec $TimeoutSec -Headers @{ 'X-Api-Key' = (Get-SendSetting WAHA_API_KEY) }
}

function Test-WahaSentMessage {
    # Did this outbox message reach the chat? 'sent' when the chat history lists it from us since $Since; 'missing' when the history
    # is readable and it is not there, or is empty though the gateway lists a message ten minutes after $After; nothing when that
    # cannot be told (an unreadable reply, a message of ours with no text).
    param([Parameter(Mandatory)][string]$File, [Parameter(Mandatory)][datetime]$Since, [Parameter(Mandatory)][scriptblock]$Caller, [datetime]$After = $Since)
    $limit = 20
    $from = [DateTimeOffset]::new($Since, [TimeSpan]::FromHours(8)).ToUnixTimeSeconds()
    try {
        $o = Read-Outbox $File
        $msgs = @(@(& $Caller "/api/$(Get-SendSetting WAHA_SESSION)/chats/$(ConvertTo-ChatId $o.To)/messages" @{ limit = $limit; downloadMedia = 'false' }) | ForEach-Object { $_ })   # a one-message reply arrives nested
        if (-not $msgs.Count) {
            $chats = @(& $Caller "/api/$(Get-SendSetting WAHA_SESSION)/chats/overview" @{ limit = $limit } | ForEach-Object { $_ })
            if ($chats | Where-Object { [long]@($_.lastMessage.timestamp)[0] -ge [DateTimeOffset]::new($After, [TimeSpan]::FromHours(8)).ToUnixTimeSeconds() + 600 }) { return 'missing' }
        }
    } catch { return }
    if (-not $msgs.Count -or @($msgs | Where-Object { $null -eq $_ -or $null -eq $_.timestamp }).Count) { return }
    $want = ($o.Body -replace '\s+', ' ').Trim(); $blind = $false
    foreach ($m in $msgs | Where-Object { $_.fromMe -and [long]$_.timestamp -ge $from }) {
        if ($null -eq $m.ack -or $m.ack -lt 1) { $blind = $blind -or $m.ack -ne -1; continue }   # an errored message did not go; a pending or unmarked one may still
        $text = if ($m.body) { $m.body } elseif ($m.caption) { $m.caption } else { $m._data.caption }
        if (-not $text) { $blind = $true; continue }
        if (($text -replace '\s+', ' ').Trim() -eq $want) { return 'sent' }
    }
    # A full window that starts after the attempt may have pushed the message out of view.
    $oldest = ($msgs | ForEach-Object { [long]$_.timestamp } | Measure-Object -Minimum).Minimum
    if (-not $blind -and -not ($msgs.Count -ge $limit -and $oldest -ge $from)) { 'missing' }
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
        [scriptblock]$VerifyCaller,   # reads a chat's history; tests pass their own, and a test that passes only -Caller never reaches a gateway
        [int]$PauseSeconds = 4
    )
    if (-not $PSBoundParameters.ContainsKey('Caller') -and -not $VerifyCaller) { $VerifyCaller = { param($path, $query) Invoke-WahaGet $path $query } }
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
        $verify = if ($VerifyCaller) { { Test-WahaSentMessage $q.File (Get-AttemptStart $LaneDir whatsapp $Key $q.File).AddSeconds(-60) $VerifyCaller -After (Get-AttemptStart $LaneDir whatsapp $Key $q.File -Latest) } }
        if ($verify -and (Get-LastSend $LaneDir whatsapp $Key $q.File).result -eq 'failed') {
            $seen = try { & $verify } catch { }
            if ($seen -ne 'missing') {
                $result = if ($seen -eq 'sent') { 'sent' } else { 'unknown' }
                Complete-Send -LaneDir $LaneDir -Channel whatsapp -Key $Key -Result $result -Message $(if ($seen) { 'found at the gateway before the retry' } else { 'the gateway could not confirm it before the retry' }) -File $q.File
                if ($result -eq 'sent') { continue } else { break }
            }
        }
        $result = Invoke-Send -LaneDir $LaneDir -Channel whatsapp -Key $Key -Folder $Folder -Recipient $q.To -File $q.File -Account $account -Count ($requests.Count - $n + 1) -Sender { & $Caller $q.Path $q.Body | Out-Null } -Verifier $verify
        if ($result -ne 'sent') { break }
    }
    $result
}

Export-ModuleMember -Function Send-OutreachWhatsApp, ConvertTo-ChatId, ConvertTo-ChatTarget, Get-WhatsAppMessages, Get-UnsentWhatsApp, Invoke-Waha, Invoke-WahaGet, Invoke-WahaDelete, Test-WahaSentMessage
