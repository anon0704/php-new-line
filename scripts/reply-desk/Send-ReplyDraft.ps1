# Sends posted reply drafts to their prospect's chat, run on the owner's named yes, or with -Auto by the headless reply-draft run once the lane has 10 clean drafts in a row.
# Each draft's bubbles (text split on lines holding only ---) go ~4s apart; the chat is then re-read and every bubble
# must be there from us, in order, exactly, else the draft stays unknown. reply-drafts.csv is the reply send log.
# -Resolve settles an unknown draft from the chat: all bubbles there -> sent; none, 10 minutes after it was marked -> posted; else stays unknown.
param(
    [Parameter(Mandatory)][string]$Lane,
    [Parameter(Mandatory)][int[]]$DraftNo,
    [switch]$Resolve,
    [switch]$Close,   # with -Resolve, owner-only after she checked the chat: a partly delivered draft is closed as sent
    [switch]$Auto,
    [Nullable[datetime]]$Now,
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
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Now) { $Now = Get-SgNow }
if (-not $Session) { $Session = Get-SendSetting WAHA_SESSION }
$dir = Join-Path $WorkspaceDir "lanes/$Lane"
if ($env:REPLY_DRAFT_HEADLESS -and -not $Auto -and -not $Resolve) { throw 'Not sent: a headless run sends only with -Auto.' }
if ($Auto -and -not (Test-AutoSendReady $dir)) { throw "Not sent: lane $Lane has $(Get-CleanStreak $dir) of 10 clean drafts in a row." }

function Get-Plain([string]$Text) { ($Text -replace '\r\n?', "`n").Trim() }
function Get-Plan([int]$N, [string]$Want = 'posted') {
    # The draft's chat and bubbles from its last row; throws when it is not in the wanted status or may not go.
    $rows = @(Read-ReplyDrafts $dir | Where-Object { [int]$_.draft_no -eq $N })
    if (-not $rows.Count) { throw "Not sent: draft $N is not in reply-drafts.csv." }
    $last = $rows[-1]
    if ($last.status -ne $Want -or $last.action -ne 'SEND') { throw "Not sent: draft $N is not a $Want SEND draft." }
    if (@($rows.key | Sort-Object -Unique).Count -ne 1) { throw "Not sent: draft $N covers more than one company." }
    $ids = $rows.msg_id
    $replies = @(Import-Csv -LiteralPath (Join-Path $dir 'replies.csv') | Where-Object { $_.msg_id -in $ids })
    $chats = @($replies.chat | Sort-Object -Unique)
    if ($chats.Count -ne 1) { throw "Not sent: draft $N resolves to $($chats.Count) chats." }
    foreach ($r in $replies) {
        $why = Test-DoNotContact $WorkspaceDir $r.number
        if ($why) { throw "Not sent: draft ${N}: $why." }
    }
    $bubbles = @((Get-Plain $last.text) -split '(?m)^[ \t]*---[ \t]*$' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not $bubbles.Count) { throw "Not sent: draft $N has no text." }
    $since = [DateTimeOffset]::new([datetime]$last.time, [timespan]::FromHours(8)).ToUnixTimeSeconds() - 60
    [pscustomobject]@{ No = $N; Key = $last.key; Chat = $chats[0]; Bubbles = $bubbles; Since = $since; Marked = [datetime]$last.time }
}
function Set-DraftStatus([int]$N, [string]$Status) { Set-ReplyDraftStatus -LaneDir $dir -DraftNo $N -Status $Status -Time (($Resolve ? $Now : (Get-SgNow)).ToString('s')) }
function Find-Bubbles($Plan, [int]$Limit) {
    # How many of the draft's bubbles are in the chat from us since $Plan.Since, in order, each message used once; throws when the chat cannot be read.
    $mine = @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($Plan.Chat))/messages" @{ limit = $Limit; downloadMedia = 'false' } | ForEach-Object { $_ } | Where-Object { $_.fromMe -and [long]$_.timestamp -ge $Plan.Since } | Sort-Object { [long]$_.timestamp } | ForEach-Object { Get-Plain $_.body })
    $at = 0; $found = 0
    foreach ($b in $Plan.Bubbles) {
        while ($at -lt $mine.Count -and $mine[$at] -cne $b) { $at++ }
        if ($at -ge $mine.Count) { break }
        $at++; $found++
    }
    $found
}

if ($Resolve) {
    $left = 0
    foreach ($n in $DraftNo) {
        $left += Invoke-WithReplyDraftLock $dir {
            $p = Get-Plan $n 'unknown'
            if ($Close) { Set-DraftStatus $n 'sent'; Write-Host "Draft ${n}: closed as sent by the owner after checking the chat; a new draft may start for this chat."; return 0 }
            $found = try { Find-Bubbles $p 200 } catch { Write-Error "Draft ${n}: read failure, status unchanged: $_" -ErrorAction Continue; return 1 }
            if ($found -eq $p.Bubbles.Count) { Set-DraftStatus $n 'sent'; Write-Host "Draft ${n}: sent"; return 0 }
            if ($found -eq 0 -and $Now -ge $p.Marked.AddMinutes(10)) { Set-DraftStatus $n 'posted'; Write-Host "Draft ${n}: none arrived; back to posted; sending still needs her named yes"; return 0 }
            if ($found -eq 0) { Write-Host "Draft ${n}: too early to call: check again after $($p.Marked.AddMinutes(10).ToString('HH:mm'))"; return 1 }
            Write-Host ("Draft ${n}: stays unknown; landed $found of $($p.Bubbles.Count): " + (($p.Bubbles | ForEach-Object -Begin { $i = 0 } -Process { "[$(if ($i++ -lt $found) { 'landed' } else { 'missing' })] $_" }) -join ' | '))
            1
        } $LockSeconds
    }
    if ($left) { exit 1 }
    return
}
$state = try { "$(& $SessionCaller)" } catch { 'unreachable' }
if ($state -ne 'WORKING') { throw "Not sent: WhatsApp is $state, not WORKING." }
Invoke-WithReplyDraftLock $dir { foreach ($n in $DraftNo) { Get-Plan $n | Out-Null } } $LockSeconds   # every draft is checked before the first bubble goes
$out = foreach ($n in $DraftNo) {
    Invoke-WithReplyDraftLock $dir {   # one draft at a time, so a batch releases the lock between drafts
        Get-Plan $n | Out-Null
        Set-DraftStatus $n 'unknown'   # written before the first bubble, so a crash never leaves it posted; its time bounds -Resolve
        $p = Get-Plan $n 'unknown'
        $i = 0
        try {
            foreach ($b in $p.Bubbles) {
                if ($i++) { Start-Sleep -Seconds $PauseSeconds }
                & $Caller '/api/sendText' @{ chatId = $p.Chat; text = $b } | Out-Null
            }
        } catch { Write-Warning "Draft ${n}: $_" }
        $found = try { Find-Bubbles $p 20 } catch { Write-Warning "Draft ${n}: read failure: $_"; -1 }
        $status = if ($found -eq $p.Bubbles.Count) { 'sent' } else { 'unknown' }
        if ($status -eq 'sent') { Set-DraftStatus $n 'sent' }
        [pscustomobject]@{ DraftNo = $n; Key = $p.Key; Bubbles = $p.Bubbles.Count; Status = $status }
    } $LockSeconds
}
$out
$bad = @($out | Where-Object Status -NE 'sent')
foreach ($b in $bad) { Write-Error "Draft $($b.DraftNo) ($($b.Key)) is unknown: run -Resolve before any resend." -ErrorAction Continue }
if ($bad.Count) { exit 1 }
