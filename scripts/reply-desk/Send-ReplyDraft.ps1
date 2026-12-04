# Sends posted reply drafts to their prospect's chat, run only on the owner's named yes for those drafts.
# Each draft's bubbles (text split on lines holding only ---) go ~4s apart; the chat is then re-read and every bubble
# must be there from us, in order, exactly, else the draft stays unknown. reply-drafts.csv is the reply send log.
param(
    [Parameter(Mandatory)][string]$Lane,
    [Parameter(Mandatory)][int[]]$DraftNo,
    [string]$WorkspaceDir,
    [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 60 },
    [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query },
    [scriptblock]$SessionCaller = { (Invoke-WahaGet "/api/sessions/$(Get-SendSetting WAHA_SESSION)").status },
    [string]$Session,
    [int]$PauseSeconds = 4,
    [int]$LockSeconds = 60
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Session) { $Session = Get-SendSetting WAHA_SESSION }
$dir = Join-Path $WorkspaceDir "lanes/$Lane"
$path = Join-Path $dir 'reply-drafts.csv'
$start = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - 5

function Get-Plain([string]$Text) { ($Text -replace '\r\n?', "`n").Trim() }
function Read-Drafts { @(Import-Csv -LiteralPath $path) }
function Write-Drafts($Rows) {   # temp file then move, so a reader never sees half a file
    $tmp = "$path.tmp"; $Rows | Export-Csv -LiteralPath $tmp -Encoding utf8; Move-Item -LiteralPath $tmp -Destination $path -Force
}
function Get-Plan([int]$N) {
    # The draft's rows, chat, number and bubbles; throws when it may not go.
    $rows = @(Read-Drafts | Where-Object { [int]$_.draft_no -eq $N })
    if (-not $rows.Count) { throw "Not sent: draft $N is not in reply-drafts.csv." }
    if ($rows | Where-Object { $_.status -ne 'posted' -or $_.action -ne 'SEND' }) { throw "Not sent: draft $N is not a posted SEND draft." }
    if (@($rows.key | Sort-Object -Unique).Count -ne 1) { throw "Not sent: draft $N covers more than one company." }
    $ids = $rows.msg_id
    $replies = @(Import-Csv -LiteralPath (Join-Path $dir 'replies.csv') | Where-Object { $_.msg_id -in $ids })
    $chats = @($replies.chat | Sort-Object -Unique)
    if ($chats.Count -ne 1) { throw "Not sent: draft $N resolves to $($chats.Count) chats." }
    foreach ($r in $replies) {
        $why = Test-DoNotContact $WorkspaceDir $r.number
        if ($why) { throw "Not sent: draft ${N}: $why." }
    }
    $bubbles = @((Get-Plain $rows[-1].text) -split '(?m)^[ \t]*---[ \t]*$' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not $bubbles.Count) { throw "Not sent: draft $N has no text." }
    [pscustomobject]@{ No = $N; Key = $rows[0].key; Chat = $chats[0]; Bubbles = $bubbles }
}
function Set-DraftStatus([int]$N, [string]$Status) {
    $all = Read-Drafts
    foreach ($r in $all | Where-Object { [int]$_.draft_no -eq $N }) { $r.status = $Status; $r.time = (Get-SgNow).ToString('s') }
    Write-Drafts $all
}

$lockPath = Join-Path $dir 'reply-drafts.lock'
$deadline = (Get-Date).AddSeconds($LockSeconds)
while ($true) {
    try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None'); break }
    catch [IO.IOException] { if ((Get-Date) -gt $deadline) { throw 'Another run is holding reply-drafts.lock.' }; Start-Sleep -Milliseconds 200 }
}
try {
    $state = try { "$(& $SessionCaller)" } catch { 'unreachable' }
    if ($state -ne 'WORKING') { throw "Not sent: WhatsApp is $state, not WORKING." }
    foreach ($n in $DraftNo) { Get-Plan $n | Out-Null }   # every draft is checked before the first bubble goes
    $out = foreach ($n in $DraftNo) {
        $p = Get-Plan $n
        Set-DraftStatus $n 'unknown'   # written before the first bubble, so a crash never leaves it posted
        $i = 0
        try {
            foreach ($b in $p.Bubbles) {
                if ($i++) { Start-Sleep -Seconds $PauseSeconds }
                & $Caller '/api/sendText' @{ chatId = $p.Chat; text = $b } | Out-Null
            }
        } catch { Write-Warning "Draft ${n}: $_" }
        $mine = try { @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($p.Chat))/messages" @{ limit = 20; downloadMedia = 'false' } | ForEach-Object { $_ } | Where-Object { $_.fromMe -and [long]$_.timestamp -ge $start } | Sort-Object { [long]$_.timestamp } | ForEach-Object { Get-Plain $_.body }) } catch { @() }
        # Each bubble must be found in order, each message used once.
        $at = 0; $ok = $true
        foreach ($b in $p.Bubbles) {
            while ($at -lt $mine.Count -and $mine[$at] -cne $b) { $at++ }
            if ($at -ge $mine.Count) { $ok = $false; break }
            $at++
        }
        $status = if ($ok) { 'sent' } else { 'unknown' }
        if ($ok) { Set-DraftStatus $n 'sent' }
        [pscustomobject]@{ DraftNo = $n; Key = $p.Key; Bubbles = $p.Bubbles.Count; Status = $status }
    }
} finally { $lock.Dispose() }
$out
$bad = @($out | Where-Object Status -NE 'sent')
foreach ($b in $bad) { Write-Error "Draft $($b.DraftNo) ($($b.Key)) is unknown: check the chat before any resend." -ErrorAction Continue }
if ($bad.Count) { exit 1 }
