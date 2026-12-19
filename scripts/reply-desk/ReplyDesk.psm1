# The WhatsApp reply desk: captures replies to sent messages, records and classifies them, and syncs prospect status.
# It starts one headless run per unanswered chat, finishes a send left part-way, posts each exchange to the lane's notify chat, takes the
# owner's word on held ones, and debugs itself when replies stop going out. Only Send-ReplyDraft.ps1 sends to a prospect. Replies live in the workspace, never in git.

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendNotice.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\TimeoutPings.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyClass.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
Import-Module (Join-Path $PSScriptRoot 'SecondOpinion.psm1')
Import-Module (Join-Path $PSScriptRoot 'OwnerWord.psm1')

$script:PageSize = 100
$script:MaxPages = 200
$script:Stamp = 'reply-desk-last-run'
$script:Sweep = 'reply-desk-last-sweep'

function Get-ReplyFiles([string]$LaneDir) {
    [pscustomobject]@{ Replies = Join-Path $LaneDir 'replies.csv'; DoNotContact = Join-Path $LaneDir 'do-not-contact.csv' }
}

function Get-Digits([string]$Text) { $Text -replace '\D', '' }

function ConvertTo-Epoch([datetime]$SgTime) { [long]([datetimeoffset]::new($SgTime.AddHours(-8), [timespan]::Zero)).ToUnixTimeSeconds() }

function Read-Csv([string]$Path) { if (Test-Path -LiteralPath $Path) { @(Import-Csv -LiteralPath $Path) } else { @() } }

function Get-WorkspaceStamp([string]$WorkspaceDir, [string]$Name) {
    $p = Join-Path $WorkspaceDir $Name
    if (Test-Path -LiteralPath $p) { ([string](Get-Content -LiteralPath $p -Raw)).Trim() }
}

function Read-Messages {
    # A chat's messages, paged until a short page whatever the gateway's ordering.
    param([scriptblock]$Caller, [string]$Session, [string]$ChatId)
    $all = @()
    for ($page = 0; $page -lt $script:MaxPages; $page++) {
        $got = @(& $Caller "/api/$Session/chats/$([uri]::EscapeDataString($ChatId))/messages" @{ limit = $script:PageSize; offset = $page * $script:PageSize; downloadMedia = 'false' } | ForEach-Object { $_ })
        $all += $got
        if ($got.Count -lt $script:PageSize) { break }
    }
    $all
}

function Get-LidMap([scriptblock]$Caller, [string]$Session) {
    # Phone digits -> linked chat id, from the gateway's lids list. A failed call throws, so the caller keeps its stamps.
    $map = @{}
    foreach ($x in @(& $Caller "/api/$Session/lids" @{ limit = 5000 } | ForEach-Object { $_ })) {
        $d = Get-Digits ([string]$x.pn); if ($d -and $x.lid) { $map[$d] = [string]$x.lid }
    }
    $map
}

function Get-MessagedProspects([string]$LaneDir) {
    # One entry per prospect with a sent WhatsApp: key, folder, number digits and the time of its first send.
    $byKey = [ordered]@{}
    foreach ($r in Read-SendLog $LaneDir 'whatsapp') {
        if ($r.result -ne 'sent' -or -not $r.recipient) { continue }
        $n = (Get-Digits $r.recipient) -replace '^(?=[89]\d{7}$)', '65'   # a number logged without its country code
        $k = "$($r.key)|$n"
        if (-not $byKey.Contains($k)) { $byKey[$k] = [pscustomobject]@{ Key = $r.key; Folder = $r.folder; Number = $n; FirstSend = [datetime]$r.time } }
    }
    @($byKey.Values)
}

function Sync-ReplyStatus {
    # Moves each prospect with a human reply from sent to replied, through Set-ProspectStatus and with no positive flag. A busy lane lock leaves it for the next run.
    param([string]$LaneDir)
    $human = Read-Csv (Get-ReplyFiles $LaneDir).Replies | Where-Object { Test-HumanReplyClass $_.class } | Group-Object key
    foreach ($g in $human) {
        $co = Get-Company $LaneDir $g.Name
        if ($co -and $co.status -eq 'sent') {
            try { Set-ProspectStatus -LaneDir $LaneDir -Key $g.Name -To replied -Actor 'reply-desk' -Reason 'whatsapp reply' } catch { }
        }
    }
}

function Test-InstantReply($Messages, $Reply) {
    # True when the reply landed within 20 seconds of our last message: faster than a person reads and types, so a machine sent it.
    $at = [long]$Reply.timestamp
    $ours = $Messages | Where-Object { $_.fromMe -and [long]$_.timestamp -le $at } | ForEach-Object { [long]$_.timestamp } | Sort-Object | Select-Object -Last 1
    $null -ne $ours -and $at - $ours -le 20
}

function Invoke-ReplyCapture {
    # Reads new replies for every lane with a reply_owner and records them; returns the counts.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir,
        [scriptblock]$Caller = { param($path, $query) Invoke-WahaGet $path $query },
        [string]$Session = (Get-SendSetting WAHA_SESSION),
        [datetime]$Now = (Get-SgNow)
    )
    $nowEpoch = ConvertTo-Epoch $Now
    $lastRun = Get-WorkspaceStamp $WorkspaceDir $script:Stamp
    $sweepKey = $Now.ToString('yyyy-MM-dd HH')   # one sweep of every messaged prospect's chat per hour, in case the chat list misses new activity
    $sweep = (Get-WorkspaceStamp $WorkspaceDir $script:Sweep) -ne $sweepKey
    $full = $sweep -or -not $lastRun
    $listed = @{}; $lids = @{}
    $out = [pscustomobject]@{ New = 0; Errors = 0; }
    try {
        foreach ($c in @(& $Caller "/api/$Session/chats" @{ limit = 5000 } | ForEach-Object { $_ })) { $listed[[string]$c.id] = [long]$c.conversationTimestamp }
        $lids = Get-LidMap $Caller $Session
    } catch { $out.Errors++; $full = $true }

    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $dir = $lane.FullName
        if (-not (Get-ReplyOwner $dir)) { continue }
        $files = Get-ReplyFiles $dir
        $seen = @{}; $human = @{}; foreach ($r in Read-Csv $files.Replies) { $seen[$r.msg_id] = $true; if (Test-HumanReplyClass $r.class) { $human[$r.key] = $true } }
        foreach ($p in Get-MessagedProspects $dir) {
            $first = ConvertTo-Epoch $p.FirstSend
            $ids = @("$($p.Number)@c.us"); if ($lids.ContainsKey($p.Number)) { $ids += $lids[$p.Number] }
            foreach ($id in $ids) {
                # A chat the gateway lists with no newer activity is skipped; one it does not list is read, since a linked-id chat may be missing from the list.
                if (-not $full -and $listed.ContainsKey($id) -and $listed[$id] -le [long]$lastRun - 60) { continue }
                try { $msgs = Read-Messages $Caller $Session $id } catch { $out.Errors++; continue }
                foreach ($m in $msgs | Sort-Object { [long]$_.timestamp }) {
                    if ($m.fromMe -or [long]$m.timestamp -lt $first - 3600 -or $seen.ContainsKey([string]$m.id)) { continue }
                    $class = Get-ReplyClass ([string]$m.body)
                    # Once a person has written in the chat, a quick answer is a live conversation; a stop request always counts.
                    if ($class -ne 'stop' -and -not $human[$p.Key] -and (Test-InstantReply $msgs $m)) { $class = 'auto' }
                    if (Test-HumanReplyClass $class) { $human[$p.Key] = $true }
                    $at = ([datetimeoffset]::FromUnixTimeSeconds([long]$m.timestamp)).ToOffset([timespan]::FromHours(8)).ToString('s')
                    $row = [pscustomobject][ordered]@{ time = $at; key = $p.Key; folder = $p.Folder; number = $p.Number; chat = $id; msg_id = [string]$m.id; text = (([string]$m.body) -replace '\s+', ' ').Trim(); class = $class }
                    # The block is written before the reply row, so a failed write is retried and a stop is never recorded without it.
                    if ($class -eq 'stop') { [pscustomobject]@{ time = $at; key = $p.Key; number = $p.Number; msg_id = [string]$m.id } | Export-Csv -LiteralPath $files.DoNotContact -Append -NoTypeInformation -Encoding utf8 }
                    $row | Export-Csv -LiteralPath $files.Replies -Append -NoTypeInformation -Encoding utf8
                    $seen[[string]$m.id] = $true
                    $out.New++
                }
            }
        }
        Sync-ReplyStatus $dir
    }
    # A sweep that ran is recorded even with a failed read, so one bad chat cannot hold the desk in full mode; a failed read keeps the run stamp, so the next run reads that chat again.
    if ($sweep) { Set-Content -LiteralPath (Join-Path $WorkspaceDir $script:Sweep) -Value $sweepKey -Encoding utf8 }
    if (-not $out.Errors) { Set-Content -LiteralPath (Join-Path $WorkspaceDir $script:Stamp) -Value $nowEpoch -Encoding utf8 }
    $out
}

function Complete-ReplyDrafts {
    # Finishes a send left part-way for 10 minutes, then posts one notice per answered reply to the lane's chat, and each held one to the owner: their words on top, ours below. A failed post is retried next run.
    param([string]$WorkspaceDir, [scriptblock]$PostCaller, [scriptblock]$Finisher, [scriptblock]$HostCaller, [datetime]$Now)
    $recent = @(Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Action -eq 'SEND' -and [datetime]$_.Time -gt $Now.AddDays(-2) })
    foreach ($d in $recent | Where-Object { $_.Status -in 'ready', 'unknown' -and [datetime]$_.Time -lt $Now.AddMinutes(-10) }) {
        try { & $Finisher $d.Lane $d.DraftNo | Out-Null } catch { Write-Warning "Draft $($d.DraftNo): $_" }
    }
    foreach ($d in $recent | Where-Object { $_.Status -in 'sent', 'held' -and -not $_.PostIds }) {
        try {
            $r = & $PostCaller '/api/sendText' @{ chatId = $(if ($d.Status -eq 'held') { Get-OwnerChat } else { Get-NoticeChat $d.LaneDir }); text = $(if ($d.Status -eq 'held') { Format-Held $d } else { "*$(if ($d.Fresh) { 'We answered' } else { 'We wrote again' }): $($d.Lane) · $($d.Company)*`n`n$(Format-Exchange $d)" }) }
            $id = if ($r.id._serialized) { $r.id._serialized } elseif ($r.id) { "$($r.id)" } else { 'posted' }
            Set-ReplyDraft $d.LaneDir $d.DraftNo @{ post_ids = $id }
        } catch { Write-Warning "Notice for draft $($d.DraftNo): $_" }
    }
    Complete-OwnerWork $recent $WorkspaceDir $PostCaller $HostCaller $Now
}

function Get-RunArgs {
    # The arguments of one headless run: listed tools and folders only. Reply: one chat, sending only through the named scripts.
    # Repair: debugs the engine in its own worktree, with no working gateway address.
    param([Parameter(Mandatory)][ValidateSet('Reply', 'Opinion', 'Repair')][string]$Kind, [string]$Chat, [string[]]$Dirs, [string]$Stamp)
    $add = ($Dirs | ForEach-Object { '"' + $_ + '"' }) -join ' '
    $common = "--permission-mode dontAsk --permission-prompts none --strict-mcp-config --add-dir $add --disallowedTools `"Read(~/.secrets/**)`" `"Read(~/.claude/*.json)`" `"Read(~/.claude.json)`" WebFetch"
    $named = { param($names) ($names | ForEach-Object { "`"Bash(pwsh -NoProfile -File ./scripts/reply-desk/$_`:*)`"" }) -join ' ' }
    switch ($Kind) {
        'Reply' { "-p `"/reply-draft $Chat`" --model sonnet --max-budget-usd 5 $common --allowedTools Read Glob Grep Skill Agent WebSearch $(& $named 'Get-PendingReply.ps1', 'Send-ReplyDraft.ps1') --disallowedTools PowerShell Edit Write" }
        'Opinion' { "-p `"/reply-draft second opinion`" --model sonnet --max-budget-usd 3 $common --allowedTools Read Glob Grep Skill WebSearch $(& $named 'Get-PendingReply.ps1', 'Save-SecondOpinion.ps1') --disallowedTools PowerShell Edit Write" }
        'Repair' { "-p `"Replies to prospects are not going out: the headless reply-draft run ended without answering one chat. Follow 'Repair' in .claude/skills/reply-draft/SKILL.md.`" --worktree reply-repair-$Stamp --model opus --max-budget-usd 20 $common --allowedTools Read Glob Grep Skill Agent Edit Write PowerShell --disallowedTools `"PowerShell(Remove-Item:*)`" `"PowerShell(curl:*)`" `"PowerShell(Invoke-WebRequest:*)`" `"PowerShell(Invoke-RestMethod:*)`" Bash" }
    }
}

function Test-RunBusy([string]$WorkspaceDir, [string]$Kind) {
    try { [IO.File]::Open((Join-Path $WorkspaceDir "reply-run-$($Kind.ToLower()).lock"), 'OpenOrCreate', 'ReadWrite', 'None').Dispose(); $false } catch [IO.IOException] { $true }
}

function Get-NewestLog([string]$WorkspaceDir, [string]$Kind, [datetime]$Since = 0) {
    Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'logs') -Filter "reply-run-$($Kind.ToLower())-*.log" -ErrorAction SilentlyContinue | Where-Object Name -GE "reply-run-$($Kind.ToLower())-$($Since.ToString('yyyyMMdd-HHmmss'))" | Sort-Object Name | Select-Object -Last 1
}

function Get-OwnerFault([string]$WorkspaceDir) {
    # The problem and the step only the owner can take, from the newest run's log; nothing when the fault is the engine's. Claude's own errors start the log.
    $log = Get-NewestLog $WorkspaceDir 'Reply'
    $text = if ($log) { "$(Get-Content -LiteralPath $log.FullName -TotalCount 1)" }
    if ($text -match '^(Failed to authenticate|Invalid API key|Not logged in|Please run /login)') { 'Claude is logged out on the PC.', 'Open PowerShell on the PC, type claude, press Enter, then type /login and sign in.' }
    elseif ($text -match "^(You've hit your|Claude (AI )?usage limit|You've reached your)") { "The Claude usage limit is reached: $text", 'Wait for the reset, or raise the limit in the Claude app.' }
}

function Invoke-ReplyWatch {
    # Starts a run for the oldest chat due one and keeps reply-watch.json: tries per chat, and the one open incident. A chat still unanswered 5 minutes after a try, with no run working on it, opens an incident:
    # a fault only the owner can fix is told at once; any other starts a repair run, and she hears when they have been answered, or after an hour if it did not work.
    param([string]$WorkspaceDir, [scriptblock]$PostCaller, [scriptblock]$Launcher, [scriptblock]$SessionCaller, [scriptblock]$Pinger, [datetime]$Now)
    $path = Join-Path $WorkspaceDir 'reply-watch.json'
    $s = try { Get-Content -LiteralPath $path -Raw -ErrorAction Stop | ConvertFrom-Json -AsHashtable } catch { @{} }   # a missing or damaged file starts afresh
    if (-not $s.chats) { $s.chats = @{} }
    $at = $Now.ToString('s')
    $open = @(Get-OpenChat $WorkspaceDir); $launch = @()
    $wa = try { "$(& $SessionCaller)" } catch { 'unreachable' }
    $tell = { param($dir, $text) try { if ($wa -eq 'WORKING') { & $PostCaller '/api/sendText' @{ chatId = (Get-NoticeChat $dir); text = $text } | Out-Null } else { & $Pinger $text }; $true } catch { $false } }
    $anyLane = (Get-ReplyLanes $WorkspaceDir | Select-Object -First 1).FullName
    if (-not $anyLane) { return }

    # WhatsApp itself: a dropped session is restarted; one that stays down 5 minutes is told on Telegram, once.
    if ($wa -eq 'WORKING') {
        if ($s.down -and $s.down.told) { [void](& $tell $anyLane "*Fixed:* WhatsApp is connected again; replies and sends have resumed.") }
        $s.Remove('down')
    } else {
        if (-not $s.down) { $s.down = @{ since = $at; told = $false } }
        if ($wa -notin 'SCAN_QR_CODE', 'STARTING') { try { & $PostCaller "/api/sessions/$(Get-SendSetting WAHA_SESSION)/restart" @{} | Out-Null } catch { } }
        if (-not $s.down.told -and $Now -ge ([datetime]$s.down.since).AddMinutes(5)) {
            $s.down.told = & $tell $anyLane "Outreach: WhatsApp is not connected, so no reply or send can go out. Please scan the QR code on the gateway dashboard$(if ($wa -eq 'unreachable') { ', after starting Docker on the PC' })."
        }
    }

    foreach ($id in @($s.chats.Keys)) { if ($s.chats[$id].msg -notin ($open | Where-Object Chat -EQ $id).Replies.msg_id) { $s.chats.Remove($id) } }
    $i = $s.incident
    if ($i -and $i.chat -notin $open.Chat) {
        $d = Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Replies.msg_id -contains $i.msg } | Select-Object -Last 1
        if (-not $d) { $s.Remove('incident'); $i = $null }   # they asked to stop meanwhile
    }
    if ($i -and $d) {
        $fix = if ($i.repair) { (Get-NewestLog $WorkspaceDir 'Repair' $i.since | Get-Content | Where-Object { $_ -match '^(Problem|Fix|Checks):' }) -join "`n" }
        if (-not $fix) { $fix = "Problem: $($i.problem)`nFix: the next try went through." }
        if ($d.Status -notin 'ready', 'unknown' -and (& $tell $i.dir "*Fixed: replies were stuck on $($d.Company)*`n$fix`nNow: $(switch ($d.Status) { 'sent' { "they have been replied to ($(([datetime]$d.Time).ToString('d MMM HH:mm')))" } 'held' { 'their reply is waiting for you' } 'owner-answered' { 'someone here had already answered them' } 'superseded' { 'they wrote again, and the next answer covers it' } default { 'no reply was needed' } }).")) { $s.Remove('incident'); $i = $null }
    }

    if ($open -and $wa -eq 'WORKING' -and -not (Test-RunBusy $WorkspaceDir 'Reply')) {
        $stuck = $open | Where-Object { $c = $s.chats[$_.Chat]; $c -and [datetime]$c.first -le $Now.AddMinutes(-5) } | Select-Object -First 1
        if ($stuck -and -not $i) {
            $problem, $step = Get-OwnerFault $WorkspaceDir
            $i = $s.incident = @{ chat = $stuck.Chat; msg = $stuck.Replies[-1].msg_id; dir = $stuck.LaneDir; since = $at; told = $false; repair = $false; problem = $(if ($problem) { $problem } else { 'the drafting run ended without an answer.' }); step = "$step" }
            if (-not $step -and (-not $s.repaired -or [datetime]$s.repaired -lt $Now.AddHours(-12))) { $i.repair = $true; $s.repaired = $at; $launch += , @('Repair', '') }
        }
        if ($i.repair -and -not $i.step -and -not (Test-RunBusy $WorkspaceDir 'Repair') -and "$(Get-NewestLog $WorkspaceDir 'Repair' $i.since | Get-Content -Raw)" -match '(?m)^Needs you: (.+)$') { $i.step = $Matches[1].Trim() }
        if ($i -and -not $i.told -and ($i.step -or ($Now -ge ([datetime]$i.since).AddMinutes(60) -and -not (Test-RunBusy $WorkspaceDir 'Repair')))) {
            $step = if ($i.step) { $i.step } else { 'Open Claude and say: debug the reply desk.' }
            $i.told = & $tell $i.dir "*Replies are stuck: $($open.Count) prospect(s) waiting*`nProblem: $($i.problem)`nWhat to do: $step`nReplies resume by themselves once it is done."
        }
        # Two quick tries, then one every 15 minutes, so one bad chat never blocks the others.
        $next = $open | Where-Object { $c = $s.chats[$_.Chat]; -not $c -or $c.tries -lt 2 -or [datetime]$c.last -le $Now.AddMinutes(-15) } | Select-Object -First 1
        if ($next) {
            $s.chats[$next.Chat] = @{ tries = 1 + [int]$s.chats[$next.Chat].tries; first = $(if ($c = $s.chats[$next.Chat]) { $c.first } else { $at }); last = $at; msg = $next.Replies[-1].msg_id }
            $launch += , @('Reply', $next.Chat)
        }
    }
    $s | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $path -Encoding utf8 -ErrorAction Stop   # before any launch, so a failed write never launches twice
    foreach ($l in $launch) { & $Launcher $l[0] $l[1] }
    [bool]$next
}

function Invoke-ReplyDesk {
    # One run: record new replies, finish and report the ones answered, then start whatever is due.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir,
        [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query },
        [scriptblock]$PostCaller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 20 },
        [string]$Session = (Get-SendSetting WAHA_SESSION),
        [datetime]$Now = (Get-SgNow),
        [scriptblock]$SessionCaller = { (Invoke-WahaGet "/api/sessions/$(Get-SendSetting WAHA_SESSION)").status },
        [scriptblock]$Pinger = { param($t) Send-TelegramText $t },
        [scriptblock]$Finisher = { param($lane, $no) & (Join-Path $PSScriptRoot 'Send-ReplyDraft.ps1') -Lane $lane -DraftNo $no },
        [scriptblock]$HostCaller = { param($to, $text, $from) Send-VisitMessage $to $text $from },
        [scriptblock]$Launcher = { param($kind, $chat) Start-Process pwsh -WindowStyle Hidden -ArgumentList (@('-NoProfile', '-File', "`"$(Join-Path $PSScriptRoot 'Start-ReplyRun.ps1')`"", '-Kind', $kind) + $(if ($chat) { '-Chat', $chat })) }
    )
    $cap = Invoke-ReplyCapture -WorkspaceDir $WorkspaceDir -Caller $ReadCaller -Session $Session -Now $Now
    try { Receive-OwnerWord $WorkspaceDir $ReadCaller $PostCaller $Finisher $Session $Now } catch { Write-Warning "Owner's answers: $_" }
    Complete-ReplyDrafts $WorkspaceDir $PostCaller $Finisher $HostCaller $Now
    $launched = Invoke-ReplyWatch $WorkspaceDir $PostCaller $Launcher $SessionCaller $Pinger $Now
    # The in-app second opinion runs hourly; one it has not given after 90 minutes is given headless, at most twice an hour.
    $mark = Join-Path $WorkspaceDir 'second-opinion-last'
    if ((Get-OpinionDue $WorkspaceDir 90 $Now) -and -not (Test-RunBusy $WorkspaceDir 'Opinion') -and (-not (Test-Path -LiteralPath $mark) -or [datetime]"$(Get-WorkspaceStamp $WorkspaceDir 'second-opinion-last')" -lt $Now.AddMinutes(-30))) {
        Set-Content -LiteralPath $mark $Now.ToString('s'); & $Launcher 'Opinion' ''
    }
    [pscustomobject]@{ New = $cap.New; ReadErrors = $cap.Errors; Launched = [bool]$launched }
}

Export-ModuleMember -Function Invoke-ReplyCapture, Invoke-ReplyDesk, Get-ReplyFiles, Get-RunArgs
