# The WhatsApp reply desk: captures replies to sent messages, records and classifies them, and syncs prospect status.
# It writes only replies.csv, reply-pings.csv and do-not-contact.csv in a lane, and changes status only through Set-ProspectStatus.
# Replies live in the workspace, never in git. Nothing here sends a reply.

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendNotice.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyClass.psm1')

$script:PageSize = 100
$script:MaxPages = 200
$script:Stamp = 'reply-desk-last-run'
$script:Sweep = 'reply-desk-last-sweep'

function Get-ReplyFiles([string]$LaneDir) {
    [pscustomobject]@{ Replies = Join-Path $LaneDir 'replies.csv'; Pings = Join-Path $LaneDir 'reply-pings.csv'; DoNotContact = Join-Path $LaneDir 'do-not-contact.csv' }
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

$script:ClassLabel = @{ stop = 'stop request'; source = 'source question'; context = 'context question'; refusal = 'refusal'; interest = 'interest or a question' }

function Get-ReplyAge([datetime]$Now, [string]$Time) {
    $span = $Now - [datetime]$Time
    if ($span.TotalHours -lt 24) { return }
    "earlier reply, $([int][Math]::Floor($span.TotalDays)) day(s) ago"
}

function Send-ReplyPings {
    # One WhatsApp post per human or stop reply not yet pinged, to the lane's notify_to chat; a failed post is retried next run.
    # Posts only: nothing is read from the chat, and no send-log row is written.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir,
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 20 },
        [datetime]$Now = (Get-SgNow)
    )
    $sent = 0; $failed = 0
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $dir = $lane.FullName
        if (-not (Get-ReplyOwner $dir)) { continue }
        $files = Get-ReplyFiles $dir
        $pinged = @{}; foreach ($p in Read-Csv $files.Pings) { $pinged[$p.msg_id] = $true }
        foreach ($r in Read-Csv $files.Replies | Where-Object { Test-HumanReplyClass $_.class } | Sort-Object time) {
            if ($pinged.ContainsKey($r.msg_id)) { continue }
            $co = try { Get-Company $dir $r.key } catch { $null }
            $name = if ($co -and $co.name) { $co.name } else { $r.key }
            $age = Get-ReplyAge $Now $r.time
            $head = "*Reply: $($lane.Name) · $name* ($($script:ClassLabel[$r.class])$(if ($age) { ", $age" }))"
            $text = "$head`n`"$($r.text)`"`n`nDraft coming: the reply-draft skill drafts and reviews it."
            try {
                & $Caller '/api/sendText' @{ chatId = (Get-NoticeChat $dir); text = $text } | Out-Null
                [pscustomobject]@{ time = $Now.ToString('s'); key = $r.key; msg_id = $r.msg_id; class = $r.class } | Export-Csv -LiteralPath $files.Pings -Append -NoTypeInformation -Encoding utf8
                $sent++
            } catch { $failed++ }
        }
    }
    [pscustomobject]@{ Sent = $sent; Failed = $failed }
}

function Get-UndraftedLane([string]$WorkspaceDir) {
    # The first lane with a human reply that has no row in reply-drafts.csv.
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory) {
        $done = @{}; foreach ($d in Read-Csv (Join-Path $lane.FullName 'reply-drafts.csv')) { $done[$d.msg_id] = $true }
        if (Read-Csv (Get-ReplyFiles $lane.FullName).Replies | Where-Object { (Test-HumanReplyClass $_.class) -and -not $done[$_.msg_id] }) { return $lane.FullName }
    }
}

function Get-ReplyDraftArgs {
    # The headless reply-draft run: listed tools and folders only, no web calls from the shell, and a spend cap.
    param([string[]]$Dirs)
    $add = ($Dirs | ForEach-Object { '"' + $_ + '"' }) -join ' '
    '-p "/reply-draft" --model sonnet --permission-mode dontAsk --permission-prompts none --max-budget-usd 5 --add-dir ' + $add + ' --allowedTools "Read Glob Grep Skill Agent WebSearch PowerShell" --disallowedTools "PowerShell(git push:*)" "PowerShell(Remove-Item:*)" "PowerShell(Invoke-WebRequest:*)" "PowerShell(curl:*)" "Bash" "Edit" "Write" "WebFetch"'
}

function Invoke-ReplyDesk {
    # One run: capture and record new replies, ping the human ones, and start a headless reply-draft run when one has no draft.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir,
        [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query },
        [scriptblock]$PostCaller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 20 },
        [string]$Session = (Get-SendSetting WAHA_SESSION),
        [datetime]$Now = (Get-SgNow),
        [scriptblock]$Launcher = { Start-Process pwsh -WindowStyle Hidden -ArgumentList '-NoProfile', '-File', "`"$(Join-Path $PSScriptRoot 'Start-ReplyDraftRun.ps1')`"" }
    )
    $cap = Invoke-ReplyCapture -WorkspaceDir $WorkspaceDir -Caller $ReadCaller -Session $Session -Now $Now
    $ping = Send-ReplyPings -WorkspaceDir $WorkspaceDir -Caller $PostCaller -Now $Now
    # The stamp holds the last start and the starts since every reply was drafted; 30 minutes apart, longer than a run may take; from the third, each start pings and they slow to every 4 hours.
    $stamp = Join-Path $WorkspaceDir 'reply-draft-run.stamp'
    $lane = Get-UndraftedLane $WorkspaceDir
    $last = [datetime]::MinValue; $tries = 0
    if (Test-Path -LiteralPath $stamp) { $t, $n = "$(Get-Content -LiteralPath $stamp -Raw)".Trim() -split ' '; [void][datetime]::TryParse($t, [ref]$last); [void][int]::TryParse($n, [ref]$tries) }
    if (-not $lane) { Remove-Item -LiteralPath $stamp -ErrorAction SilentlyContinue }
    $launch = $lane -and $last -lt $Now.AddMinutes($(if ($tries -lt 3) { -30 } else { -240 }))
    if ($launch) {
        Set-Content -LiteralPath $stamp "$($Now.ToString('s')) $($tries + 1)"; & $Launcher
        if ($tries -ge 2) { try { & $PostCaller '/api/sendText' @{ chatId = (Get-NoticeChat $lane); text = "Auto-drafting has started $($tries + 1) times and replies are still waiting; it retries every 4 hours. Cause: the newest reply-draft log in the workspace logs folder." } | Out-Null } catch { } }
    }
    [pscustomobject]@{ New = $cap.New; Pinged = $ping.Sent; PingFailed = $ping.Failed; ReadErrors = $cap.Errors; Launched = $launch }
}

Export-ModuleMember -Function Invoke-ReplyCapture, Send-ReplyPings, Invoke-ReplyDesk, Get-ReplyFiles, Get-ReplyDraftArgs
