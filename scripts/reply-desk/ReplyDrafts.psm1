# reply-drafts.csv in a lane, the reply send log: every write holds the lane's reply-drafts.lock and goes through a temp file and a move.
# Status: ready, unknown (being sent, or not confirmed), sent, skipped, held (needs the owner), owner-answered, superseded (they wrote again before it went).
$ErrorActionPreference = 'Stop'   # a status that cannot be written must stop the send

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyClass.psm1')

$script:Columns = 'time', 'key', 'msg_id', 'draft_no', 'action', 'status', 'text', 'post_ids'
$script:Held = @{}

function Invoke-WithReplyDraftLock([string]$LaneDir, [scriptblock]$Body, [int]$Seconds = 60) {
    # A caller already holding the lock may call another writer: it is not taken twice.
    $path = Join-Path $LaneDir 'reply-drafts.lock'
    if ($script:Held[$path]) { return & $Body }
    $deadline = (Get-Date).AddSeconds($Seconds)
    while ($true) {
        try { $fs = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None'); break }
        catch [IO.IOException] { if ((Get-Date) -gt $deadline) { throw 'Another run is holding reply-drafts.lock.' }; Start-Sleep -Milliseconds 200 }
    }
    $script:Held[$path] = $true
    try { & $Body } finally { $script:Held.Remove($path); $fs.Dispose() }
}

function Read-ReplyDrafts([string]$LaneDir) {
    $p = Join-Path $LaneDir 'reply-drafts.csv'
    if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() }
}

function Write-ReplyDrafts([string]$LaneDir, $Rows) {
    $p = Join-Path $LaneDir 'reply-drafts.csv'; $tmp = "$p.tmp"
    @($Rows | Select-Object $script:Columns) | Export-Csv -LiteralPath $tmp -Encoding utf8
    Move-Item -LiteralPath $tmp -Destination $p -Force
}

function Add-ReplyDraft {
    # Writes one draft, a row per reply it answers, under the next free number; returns the number.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Replies, [Parameter(Mandatory)][string]$Action, [Parameter(Mandatory)][string]$Status, [string]$Text, [string]$Time = (Get-SgNow).ToString('s'), [int]$LockSeconds = 60)
    Invoke-WithReplyDraftLock $LaneDir {
        $all = @(Read-ReplyDrafts $LaneDir)
        $no = 1 + [int]($all | ForEach-Object { [int]$_.draft_no } | Measure-Object -Maximum).Maximum
        Write-ReplyDrafts $LaneDir ($all + @($Replies | ForEach-Object { [pscustomobject]@{ time = $Time; key = $_.key; msg_id = $_.msg_id; draft_no = $no; action = $Action; status = $Status; text = $Text; post_ids = '' } }))
        $no
    } $LockSeconds
}

function Set-ReplyDraft {
    # Sets the given columns on every row of one draft, under the lock.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][int]$DraftNo, [Parameter(Mandatory)][hashtable]$Set)
    Invoke-WithReplyDraftLock $LaneDir {
        $all = Read-ReplyDrafts $LaneDir
        foreach ($r in $all | Where-Object { [int]$_.draft_no -eq $DraftNo }) { foreach ($c in $Set.Keys) { $r.$c = $Set[$c] } }
        Write-ReplyDrafts $LaneDir $all
    }
}

function Get-ReplyLanes([string]$WorkspaceDir) { @(Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue | Where-Object { Get-ReplyOwner $_.FullName }) }

function Read-Replies([string]$LaneDir) { $p = Join-Path $LaneDir 'replies.csv'; if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() } }

function Get-OpenChat([string]$WorkspaceDir) {
    # Each chat with a human reply that no lane's reply-drafts.csv covers, oldest first. A number that asked to stop is never open.
    $lanes = Get-ReplyLanes $WorkspaceDir
    $done = @{}; foreach ($l in $lanes) { foreach ($d in Read-ReplyDrafts $l.FullName) { $done[$d.msg_id] = $true } }
    $out = foreach ($l in $lanes) {
        foreach ($g in Read-Replies $l.FullName | Where-Object { (Test-HumanReplyClass $_.class) -and -not $done[$_.msg_id] } | Group-Object key, chat) {
            $g.Group | ForEach-Object { $done[$_.msg_id] = $true }   # a reply logged in two lanes is answered in the first
            if (Test-DoNotContact $WorkspaceDir $g.Group[0].number) { continue }
            $r = @($g.Group | Sort-Object time)
            [pscustomobject]@{ Lane = $l.Name; LaneDir = $l.FullName; Key = $r[0].key; Folder = $r[0].folder; Chat = $r[0].chat; Number = $r[0].number; Time = $r[0].time; Replies = $r }
        }
    }
    @($out | Sort-Object Time)
}

function Get-AnsweredDraft([string]$WorkspaceDir) {
    # Every draft as one object with the replies it answered.
    foreach ($l in Get-ReplyLanes $WorkspaceDir) {
        $replies = @{}; foreach ($r in Read-Replies $l.FullName) { $replies[$r.msg_id] = $r }
        foreach ($g in Read-ReplyDrafts $l.FullName | Group-Object draft_no) {
            $d = $g.Group[-1]
            $co = try { Get-Company $l.FullName $d.key } catch { }
            [pscustomobject]@{ Lane = $l.Name; LaneDir = $l.FullName; DraftNo = [int]$d.draft_no; Key = $d.key; Company = $(if ($co.name) { $co.name } else { $d.key }); Action = $d.action; Status = $d.status; Time = $d.time; Text = $d.text; PostIds = $d.post_ids
                Replies = @($g.Group.msg_id | Select-Object -Unique | ForEach-Object { $replies[$_] } | Where-Object { $_ } | Sort-Object time) }
        }
    }
}

function Format-Exchange($Draft, [string]$Answer = 'We replied') {
    # Their words on top, ours below, each with its date and time.
    $t = { param($x) ([datetime]$x).ToString('d MMM HH:mm') }
    $theirs = ($Draft.Replies | ForEach-Object { "($(& $t $_.time)) $($_.text)" }) -join "`n"
    "*They wrote*`n$theirs" + $(if ($Draft.Text) { "`n`n*$Answer* ($(& $t $Draft.Time))`n$($Draft.Text -replace '(?m)^[ \t]*---[ \t]*\r?\n?')" })
}

function Format-Held($Draft, [string]$Why) {
    "*Needs you: $($Draft.Lane) · $($Draft.Company)*`n$(Format-Exchange $Draft 'Not sent')`n$(if ($Why) { "`n*Why:* $Why`n" })Answer them yourself, or tell Claude to send draft $($Draft.DraftNo)."
}

Export-ModuleMember -Function Invoke-WithReplyDraftLock, Read-ReplyDrafts, Add-ReplyDraft, Set-ReplyDraft, Get-ReplyLanes, Get-OpenChat, Get-AnsweredDraft, Format-Exchange, Format-Held
