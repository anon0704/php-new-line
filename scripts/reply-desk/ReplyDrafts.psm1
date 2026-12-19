# reply-drafts.csv in a lane, the reply send log: every write holds the lane's reply-drafts.lock and goes through a temp file and a move.
# Status: ready, unknown (being sent, or not confirmed), sent, skipped, held (needs the owner), taught (the owner said what to answer, at `time`; its chat is open again), owner-answered, superseded (a later answer covers it).
$ErrorActionPreference = 'Stop'   # a status that cannot be written must stop the send

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyClass.psm1')

$script:Columns = 'time', 'key', 'msg_id', 'draft_no', 'action', 'status', 'text', 'post_ids', 'visit', 'about', 'told', 'learn', 'owner_said'
$script:Closed = 'ready', 'unknown', 'sent', 'skipped', 'posted', 'owner-answered', 'superseded'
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
    if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p | Select-Object $script:Columns) } else { @() }
}

function Write-ReplyDrafts([string]$LaneDir, $Rows) {
    $p = Join-Path $LaneDir 'reply-drafts.csv'; $tmp = "$p.tmp"
    @($Rows | Select-Object $script:Columns) | Export-Csv -LiteralPath $tmp -Encoding utf8
    Move-Item -LiteralPath $tmp -Destination $p -Force
}

function Add-ReplyDraft {
    # Writes one draft, a row per reply it answers, under the next free number; returns the number.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Replies, [Parameter(Mandatory)][string]$Action, [Parameter(Mandatory)][string]$Status, [string]$Text, [string]$Time = (Get-SgNow).ToString('s'), [int]$LockSeconds = 60, [hashtable]$More = @{})
    Invoke-WithReplyDraftLock $LaneDir {
        $all = @(Read-ReplyDrafts $LaneDir)
        $no = 1 + [int]($all | ForEach-Object { [int]$_.draft_no } | Measure-Object -Maximum).Maximum
        Write-ReplyDrafts $LaneDir ($all + @($Replies | ForEach-Object { [pscustomobject](@{ time = $Time; key = $_.key; msg_id = $_.msg_id; draft_no = $no; action = $Action; status = $Status; text = $Text } + $More) }))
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
    # Each chat with a human reply that no draft covers, or whose draft the owner has answered, oldest first; a reply still held is answered with it.
    # A number that asked to stop is never open.
    $lanes = Get-ReplyLanes $WorkspaceDir
    $done = @{}; foreach ($l in $lanes) { foreach ($d in Read-ReplyDrafts $l.FullName) { $done[$d.msg_id] = $d } }
    $out = foreach ($l in $lanes) {
        foreach ($g in Read-Replies $l.FullName | Where-Object { (Test-HumanReplyClass $_.class) -and $done[$_.msg_id].status -notin $script:Closed } | Group-Object key, chat) {
            $old = @($g.Group | ForEach-Object { $done[$_.msg_id] } | Where-Object { $_ })
            if ($old.Count -eq $g.Count -and 'taught' -notin $old.status) { continue }   # every reply is held: it waits for the owner
            $g.Group | ForEach-Object { $done[$_.msg_id] = @{ status = 'sent' } }   # a reply logged in two lanes is answered in the first
            if (Test-DoNotContact $WorkspaceDir $g.Group[0].number) { continue }
            $r = @($g.Group | Sort-Object time)
            [pscustomobject]@{ Lane = $l.Name; LaneDir = $l.FullName; Key = $r[0].key; Folder = $r[0].folder; Chat = $r[0].chat; Number = $r[0].number; Time = $r[0].time; Replies = $r; Held = @(($old | Where-Object status -EQ 'held').msg_id)
                New = @($r | Where-Object { $_.msg_id -notin ($old | Where-Object { $_.status -eq 'taught' -and $_.told }).msg_id })   # not yet answered: none when only the owner has spoken since
                OwnerSaid = (($old | Where-Object status -EQ 'taught').owner_said | Select-Object -Unique) -join "`n"
                SaidAt = [long]($old | Where-Object status -EQ 'taught' | ForEach-Object { [DateTimeOffset]::new([datetime]$_.time, [timespan]::FromHours(8)).ToUnixTimeSeconds() } | Measure-Object -Maximum).Maximum }
        }
    }
    @($out | Sort-Object Time)
}

function Get-AnsweredDraft([string]$WorkspaceDir) {
    # Every draft, by number, as one object with the replies it answered. Fresh: their last one had no answer before. Burst: all they wrote since our last message, unanswered parts too. Agreed: its one time accepts what they wrote; a question does not, unless it only asks for something like the address.
    foreach ($l in Get-ReplyLanes $WorkspaceDir) {
        $replies = @{}; foreach ($r in Read-Replies $l.FullName) { $replies[$r.msg_id] = $r }
        $went = @{}; $passed = @{}; $ok = @{}
        foreach ($g in Read-ReplyDrafts $l.FullName | Group-Object draft_no | Sort-Object { [int]$_.Name }) {
            $d = $g.Group[-1]
            $co = try { Get-Company $l.FullName $d.key } catch { }
            $mine = @($g.Group.msg_id | Select-Object -Unique | ForEach-Object { $replies[$_] } | Where-Object { $_ } | Sort-Object time)
            $fresh = -not ($mine -and $went[$mine[-1].msg_id]); $in = "$($d.key)|$($mine[0].chat)"; $burst = @(@($passed[$in]) + $mine | Where-Object { $_ -and -not $went[$_.msg_id] } | Sort-Object time, msg_id -Unique)
            $asks = $d.text -split '(?<=[.!?])\s+|\n' | Where-Object { $_ -match '\?\s*$' -and ($_ -match '\d[ap]m\b' -or $_ -notmatch '(?i)^\W*(which|where|who)\b|\b(address|share|send|software)\b') }
            $agreed = $d.visit -and $d.visit -notmatch ';' -and (($fresh -and -not $asks) -or $ok[$d.key] -eq $d.visit)
            if ($d.action -eq 'SKIP' -or $d.status -in 'skipped', 'superseded') { $passed[$in] = $burst }
            elseif ($d.status -in 'ready', 'unknown', 'sent', 'owner-answered' -or ($d.status -eq 'taught' -and $d.told)) {
                $passed[$in] = $null; $mine | ForEach-Object { $went[$_.msg_id] = $true }
                if ($d.visit -and $d.status -ne 'owner-answered') { $ok[$d.key] = $(if ($agreed) { $d.visit }) }
            }
            [pscustomobject]@{ Lane = $l.Name; LaneDir = $l.FullName; DraftNo = [int]$d.draft_no; Key = $d.key; Company = $(if ($co.name) { $co.name } else { $d.key }); Action = $d.action; Status = $d.status; Time = $d.time; Text = $d.text; PostIds = $d.post_ids; Visit = $d.visit; About = $d.about; Told = $d.told; Learn = $d.learn; OwnerSaid = $d.owner_said
                Replies = $mine; Fresh = $fresh; Burst = $burst; Agreed = [bool]$agreed }
        }
    }
}

function Format-Exchange($Draft, [string]$Answer = 'We replied') {
    # All they wrote, then our answer to it, each with its date and time. A message the owner asked for answers nothing of theirs, and says so.
    $t = { param($x) ([datetime]$x).ToString('d MMM HH:mm') }
    $theirs = ($Draft.Burst | ForEach-Object { "($(& $t $_.time)) $($_.text)" }) -join "`n"
    $(if ($Draft.Fresh) { "*They wrote*`n$theirs" } else { 'The owner asked for this one. They have not replied to our last message yet.' }) + $(if ($Draft.Text) { "`n`n*$Answer* ($(& $t $Draft.Time))`n$($Draft.Text -replace '(?m)^[ \t]*---[ \t]*\r?\n?')" })
}

function Format-Chat($Msgs) {
    # The chat as lines to read, oldest first.
    @($Msgs | Sort-Object { [long]$_.timestamp } | ForEach-Object { "$([DateTimeOffset]::FromUnixTimeSeconds([long]$_.timestamp).ToOffset([timespan]::FromHours(8)).ToString('yyyy-MM-dd HH:mm')) $(if ($_.fromMe) { 'US' } else { 'THEM' }): $(if ($_.hasMedia) { '[picture, voice note or file] ' })$($_.body)" })
}

function Get-DraftLabel($Draft) { "$($Draft.Lane.Substring(0, 1))$($Draft.DraftNo)".ToUpper() }   # B12: how the owner names a draft in either lane

function Format-Held($Draft, [string]$Why) {
    $k = Get-DraftLabel $Draft
    "*Needs you: $k · $($Draft.Lane) · $($Draft.Company)*`n$(Format-Exchange $Draft 'Suggested answer, not sent')`n$(if ($Why) { "`n*Why:* $Why`n" })$(if ($Draft.Learn) { "`n*If you send it, I will answer this myself next time:* $($Draft.Learn)`n" })`nReply here: *$k send*, *$k skip*, or *$k* and what to tell them in your own words."
}

Export-ModuleMember -Function Invoke-WithReplyDraftLock, Read-ReplyDrafts, Add-ReplyDraft, Set-ReplyDraft, Get-ReplyLanes, Get-OpenChat, Get-AnsweredDraft, Format-Exchange, Format-Chat, Format-Held, Get-DraftLabel
