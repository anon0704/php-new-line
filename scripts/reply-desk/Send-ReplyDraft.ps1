# Sends posted reply drafts to their prospect's chat, run only on the owner's named yes for those drafts.
# Each draft's bubbles (text split on lines holding only ---) go ~4s apart; the chat is then re-read and every bubble
# must be there from us exactly, else the draft is marked unknown. reply-drafts.csv is the reply send log.
param(
    [Parameter(Mandatory)][string]$Lane,
    [Parameter(Mandatory)][int[]]$DraftNo,
    [string]$WorkspaceDir,
    [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 60 },
    [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query },
    [scriptblock]$SessionCaller = { (Invoke-WahaGet "/api/sessions/$(Get-SendSetting WAHA_SESSION)").status },
    [string]$Session,
    [int]$PauseSeconds = 4
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Session) { $Session = Get-SendSetting WAHA_SESSION }
$dir = Join-Path $WorkspaceDir "lanes/$Lane"
$path = Join-Path $dir 'reply-drafts.csv'
$drafts = @(Import-Csv -LiteralPath $path)
$replies = @(Import-Csv -LiteralPath (Join-Path $dir 'replies.csv'))
$blocked = @(Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory | ForEach-Object { $f = Join-Path $_.FullName 'do-not-contact.csv'; if (Test-Path -LiteralPath $f) { Import-Csv -LiteralPath $f | ForEach-Object number } })

$state = try { "$(& $SessionCaller)" } catch { 'unreachable' }
if ($state -ne 'WORKING') { throw "Not sent: WhatsApp is $state, not WORKING." }

function Get-Plain([string]$Text) { ($Text -replace '\r', '').Trim() }

# Every draft is checked before the first bubble goes.
$plans = foreach ($n in $DraftNo) {
    $rows = @($drafts | Where-Object { [int]$_.draft_no -eq $n })
    if (-not $rows.Count) { throw "Not sent: draft $n is not in reply-drafts.csv." }
    if ($rows | Where-Object { $_.status -ne 'posted' -or $_.action -ne 'SEND' }) { throw "Not sent: draft $n is not a posted SEND draft." }
    $reply = $replies | Where-Object { $_.key -eq $rows[0].key } | Sort-Object time | Select-Object -Last 1
    if (-not $reply) { throw "Not sent: no reply from $($rows[0].key) in replies.csv." }
    if ($blocked -contains $reply.number) { throw "Not sent: $($rows[0].key) is in do-not-contact.csv." }
    [pscustomobject]@{ No = $n; Rows = $rows; Chat = $reply.chat; Bubbles = @((Get-Plain $rows[0].text) -split '\n---\n' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
}
$out = foreach ($p in $plans) {
    $rows = $p.Rows; $bubbles = $p.Bubbles; $n = $p.No
    $since = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 60
    $i = 0
    try {   # a failed post stops this draft; the re-read below decides its status
        foreach ($b in $bubbles) {
            if ($i++) { Start-Sleep -Seconds $PauseSeconds }
            & $Caller '/api/sendText' @{ chatId = $p.Chat; text = $b } | Out-Null
        }
    } catch { Write-Warning "Draft ${n}: $_" }
    $seen = try { @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($p.Chat))/messages" @{ limit = 20; downloadMedia = 'false' } | ForEach-Object { $_ } | Where-Object { $_.fromMe -and [long]$_.timestamp -ge $since } | ForEach-Object { Get-Plain $_.body }) } catch { @() }
    $status = if (@($bubbles | Where-Object { $seen -cnotcontains $_ }).Count) { 'unknown' } else { 'sent' }
    foreach ($r in $rows) { $r.status = $status; $r.time = (Get-SgNow).ToString('s') }
    [pscustomobject]@{ DraftNo = $n; Key = $rows[0].key; Bubbles = $bubbles.Count; Status = $status }
}
$drafts | Export-Csv -LiteralPath $path -Encoding utf8
$out
