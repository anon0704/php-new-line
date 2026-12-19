# Records one reviewed answer to a prospect's reply and sends it: -Chat -LastMsg -Action SEND|SKIP|HOLD -Text, bubbles parted by |||.
# The chat comes from replies.csv; it is re-read first, and nothing goes if they wrote again or we already answered.
# Bubbles go ~4s apart and the chat is read again: every one there, in order, is 'sent', else 'unknown'.
# -DraftNo finishes a draft left ready, held or unknown, sending only the bubbles that never arrived. HOLD sends nothing and tells the owner.
param(
    [Parameter(Mandatory)][string]$Lane,
    [Parameter(Mandatory, ParameterSetName = 'New')][string]$Chat,
    [Parameter(Mandatory, ParameterSetName = 'New')][string]$LastMsg,
    [Parameter(Mandatory, ParameterSetName = 'New')][ValidateSet('SEND', 'SKIP', 'HOLD')][string]$Action,
    [Parameter(ParameterSetName = 'New')][string]$Text,
    [Parameter(ParameterSetName = 'New')][string]$Why,
    [Parameter(Mandatory, ParameterSetName = 'Finish')][int]$DraftNo,
    [string]$WorkspaceDir, [string]$Session, [int]$PauseSeconds = 4,
    [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 60 },
    [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query },
    [scriptblock]$SessionCaller = { (Invoke-WahaGet "/api/sessions/$(Get-SendSetting WAHA_SESSION)").status }
)
$ErrorActionPreference = 'Stop'
if ($env:REPLY_REPAIR) { throw 'Not sent: a repair run never messages a prospect.' }
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendNotice.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Session) { $Session = Get-SendSetting WAHA_SESSION }
$dir = Join-Path $WorkspaceDir "lanes/$Lane"
$maxPerDay = 5   # automatic answers to one company in 24 hours, so two machines never talk to each other for long

function Get-Plain([string]$T) { ($T -replace '\r\n?', "`n").Trim() }
function Get-Bubbles([string]$T) { @((Get-Plain $T) -split '(?m)^[ \t]*---[ \t]*$' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
function Read-Chat([string]$Id) { @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($Id))/messages" @{ limit = 60; downloadMedia = 'false' } | ForEach-Object { $_ } | Sort-Object { [long]$_.timestamp }) }
function ConvertTo-Epoch([string]$T) { [DateTimeOffset]::new([datetime]$T, [timespan]::FromHours(8)).ToUnixTimeSeconds() }
function Find-Bubbles([string]$Id, $Bubbles, [long]$Since) {
    # How many of the bubbles are in the chat from us since then, in order, and how many messages we sent in all.
    $mine = @(Read-Chat $Id | Where-Object { $_.fromMe -and [long]$_.timestamp -ge $Since } | ForEach-Object { Get-Plain $_.body })
    $at = 0; $found = 0
    foreach ($b in $Bubbles) { while ($at -lt $mine.Count -and $mine[$at] -cne $b) { $at++ }; if ($at -ge $mine.Count) { break }; $at++; $found++ }
    @{ Found = $found; Ours = $mine.Count }
}
function Suspend-Draft([int]$N, [string]$Reason) {
    Set-ReplyDraft $dir $N @{ status = 'held' }
    $d = Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Lane -eq $Lane -and $_.DraftNo -eq $N }
    & $Caller '/api/sendText' @{ chatId = (Get-NoticeChat $dir); text = "*Needs you: $Lane · $($d.Company)*`n$(Format-Exchange $d 'Not sent')`n`n*Why:* $Reason`nAnswer them yourself, or tell Claude to send draft $N." } | Out-Null
    "draft ${N}: held: $Reason"
}

$state = try { "$(& $SessionCaller)" } catch { 'unreachable' }
if ($state -ne 'WORKING') { throw "Not sent: WhatsApp is $state, not WORKING." }

Invoke-WithReplyDraftLock $dir {
    if ($PSCmdlet.ParameterSetName -eq 'New') {
        $c = Get-OpenChat $WorkspaceDir | Where-Object { $_.Lane -eq $Lane -and $_.Chat -eq $Chat }
        if (-not $c) { throw 'Not sent: this chat has no unanswered reply.' }
        $at = $c.Replies | Where-Object msg_id -EQ $LastMsg
        if (-not $at -or $c.Replies[-1].msg_id -ne $LastMsg) { throw 'Not sent: they wrote again. Run Get-PendingReply.ps1 and answer all of it.' }
        $Text = $Text -replace '\s*\|\|\|\s*', "`n---`n"
        if ($Action -eq 'SKIP') { return "draft $(Add-ReplyDraft $dir $c.Replies SKIP skipped): skipped" }
        if (-not (Get-Bubbles $Text)) { throw 'Not sent: no text.' }
        if ($Text -match '(?i)https?://|www\.|\S+@\S+\.\S+|\[[^\]\n]+\]|\$\s?\d|\bS?GD\s?\d|\d{4}[ -]?\d{4}') { throw "Not sent: '$($Matches[0])' is not allowed in a reply (no links, contacts, prices or placeholders). Reword it." }
        $since = ConvertTo-Epoch $at.time
        $after = @(Read-Chat $Chat | Where-Object { [long]$_.timestamp -gt $since })
        if ($after | Where-Object fromMe) { return "draft $(Add-ReplyDraft $dir $c.Replies SEND owner-answered $Text): someone here already answered; nothing sent" }
        $auto = @{}; Import-Csv -LiteralPath (Join-Path $dir 'replies.csv') | Where-Object class -EQ 'auto' | ForEach-Object { $auto[$_.msg_id] = $true }
        if ($after | Where-Object { -not $auto["$($_.id)"] }) { throw 'Not sent: they wrote again. Wait a minute, run Get-PendingReply.ps1 and answer all of it.' }
        $n = Add-ReplyDraft $dir $c.Replies SEND ready $Text
        if ($Action -eq 'HOLD') { return Suspend-Draft $n $Why }
        $recent = @(Read-ReplyDrafts $dir | Where-Object { $_.key -eq $c.Key -and $_.status -eq 'sent' -and [datetime]$_.time -gt (Get-SgNow).AddHours(-24) } | Group-Object draft_no).Count
        if ($recent -ge $maxPerDay) { return Suspend-Draft $n "we already answered them $recent times in 24 hours; it may be a machine" }
    } else { $n = $DraftNo }

    $d = Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Lane -eq $Lane -and $_.DraftNo -eq $n }
    if (-not $d -or $d.Action -ne 'SEND' -or $d.Status -notin 'ready', 'held', 'unknown') { throw "Not sent: draft $n is not waiting to go." }
    $to = @($d.Replies.chat | Sort-Object -Unique)
    if ($to.Count -ne 1) { throw "Not sent: draft $n resolves to $($to.Count) chats." }
    $stop = Test-DoNotContact $WorkspaceDir $d.Replies[0].number; if ($stop) { throw "Not sent: $stop." }
    $bubbles = Get-Bubbles $d.Text; $skip = 0
    if ($d.Status -eq 'unknown') {
        $since = (ConvertTo-Epoch $d.Time) - 60
        $seen = Find-Bubbles $to[0] $bubbles $since
        if ($seen.Ours -gt $seen.Found) { return Suspend-Draft $n 'part of it may have gone, in a form the check cannot match; look at the chat' }
        $skip = $seen.Found
    } else {
        $now = Get-SgNow; $since = (ConvertTo-Epoch $now.ToString('s')) - 60
        Set-ReplyDraft $dir $n @{ status = 'unknown'; time = $now.ToString('s') }   # before the first bubble, so a crash never leaves it ready
    }
    try {
        for ($i = $skip; $i -lt $bubbles.Count; $i++) {
            if ($i -gt $skip) { Start-Sleep -Seconds $PauseSeconds }
            & $Caller '/api/sendText' @{ chatId = $to[0]; text = $bubbles[$i] } | Out-Null
        }
    } catch { Write-Warning "Draft ${n}: $_" }
    $got = try { (Find-Bubbles $to[0] $bubbles $since).Found } catch { Write-Warning "Draft ${n}: read failure: $_"; -1 }
    if ($got -eq $bubbles.Count) { Set-ReplyDraft $dir $n @{ status = 'sent' }; return "draft ${n}: sent" }
    if ($d.Status -eq 'unknown') { return Suspend-Draft $n "$([Math]::Max(0, $got)) of $($bubbles.Count) messages arrived after a second try" }
    "draft ${n}: unknown: the reply desk finishes it in 10 minutes"
}
