# The lane's send-queue.csv: today's emails and WhatsApps at random times between 9:00 and 20:00
# Singapore time, within the shared daily cap (U4). The queue only says when; the send log says what went.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-Email.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')

$script:DailyCap = Get-DailyCap
$script:FollowUpCap = 7   # of the daily cap, at most this many are follow-ups (Email 2 / WhatsApp 2)
$script:HeldLocks = @{}
$script:StartHour = 9
$script:EndHour = 20
$script:FollowUp = @{ 'email-\d+\.txt$' = 'email.txt'; 'whatsapp2\.txt$' = 'whatsapp.txt' }   # Email 2 / WhatsApp 2: due follow_up_days after the first's logged send

function Get-QueuePath([string]$LaneDir) { Join-Path $LaneDir 'send-queue.csv' }

function Read-SendQueue([string]$LaneDir) {
    $p = Get-QueuePath $LaneDir
    if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() }
}

function Write-SendQueue([string]$LaneDir, $Rows) {
    $p = Get-QueuePath $LaneDir
    if (@($Rows).Count) { @($Rows) | Select-Object key, folder, channel, file, due, note | Export-Csv -LiteralPath $p -NoTypeInformation -Encoding utf8 }
    elseif (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p }
}

function Invoke-WithQueueLock([string]$WorkspaceDir, [scriptblock]$Body) {
    # One writer to any lane's send-queue.csv at a time (send-queue.lock). Separate from send.lock, which Start-Send takes
    # inside Invoke-DueSends. A writer already holding the lock may call another: it is not taken twice.
    $path = Join-Path $WorkspaceDir 'send-queue.lock'
    if ($script:HeldLocks[$path]) { return & $Body }
    $deadline = (Get-Date).AddSeconds(60)
    while ($true) {
        try { $fs = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None'); break }
        catch [IO.IOException] { if ((Get-Date) -gt $deadline) { throw 'Another writer is holding send-queue.lock.' }; Start-Sleep -Milliseconds 200 }
    }
    $script:HeldLocks[$path] = $true
    try { & $Body } finally { $script:HeldLocks.Remove($path); $fs.Dispose() }
}

function Get-RandomTimes([int]$Count, [datetime]$From, [datetime]$To) {
    if ($Count -le 0) { return @() }
    $span = [int][Math]::Max(1, ($To - $From).TotalMinutes)
    @(1..$Count | ForEach-Object { $From.AddMinutes((Get-Random -Maximum $span)) } | Sort-Object)
}

function Get-Window([datetime]$Day, [datetime]$Now) {
    $start = $Day.Date.AddHours($script:StartHour); $end = $Day.Date.AddHours($script:EndHour)
    if ($Now -gt $start) { $start = $Now }
    @($start, $end)
}

function Get-SendSchedule([string]$LaneDir) {
    # lane.md send_schedule: now sends each item as soon as it is queued; anything else is random.
    $md = Join-Path $LaneDir 'lane.md'
    if ((Test-Path -LiteralPath $md) -and (Select-String -LiteralPath $md -Pattern '^\s*send_schedule:\s*now\s*$' -Quiet)) { 'now' } else { 'random' }
}

function Get-FollowUpDays([string]$LaneDir) {
    # lane.md follow_up_days: the days from Email 1's (WhatsApp 1's) logged send to Email 2 (WhatsApp 2).
    $md = Join-Path $LaneDir 'lane.md'
    $m = if (Test-Path -LiteralPath $md) { Select-String -LiteralPath $md -Pattern '^\s*follow_up_days:\s*(\d+)\s*$' | Select-Object -First 1 }
    if ($m) { [int]$m.Matches[0].Groups[1].Value }
}

function Get-FirstFile([string]$File) {
    # For an Email 2 or WhatsApp 2 outbox file, the leaf name of the first one it follows; otherwise nothing.
    foreach ($k in $script:FollowUp.Keys) { if ($File -match $k) { return $script:FollowUp[$k] } }
}

function Get-RowFile([string]$LaneDir, $Row) { Join-Path $LaneDir "prospects/$($Row.folder)/$($Row.file)" }

function Get-RowWeight([string]$LaneDir, $Row) {
    # Places in the daily cap the row will use: 1, or a WhatsApp's unsent messages.
    if ($Row.channel -ne 'whatsapp') { return 1 }
    [Math]::Max(1, @(Get-UnsentWhatsApp $LaneDir $Row.key (Get-RowFile $LaneDir $Row)).Count)
}

function Test-InLog([string]$LaneDir, $Row) {
    # Already went: a log row that did not fail, for every one of a WhatsApp's messages.
    $files = if ($Row.channel -eq 'whatsapp') { Get-WhatsAppMessages (Get-RowFile $LaneDir $Row) } else { @(Get-RowFile $LaneDir $Row) }
    foreach ($f in $files) {
        $last = Get-LastSend $LaneDir $Row.channel $Row.key $f
        if (-not $last -or $last.result -eq 'failed') { return $false }
    }
    $true
}

function Add-ToSendQueue {
    # Queues items (key, folder, channel, file) for email or WhatsApp. Skips any already queued or sent on that channel.
    # Each gets a provisional due (a follow-up: follow_up_days ahead), then Update-SendPlan plans every unsent row.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][object[]]$Items,
        [datetime]$Now = (Get-SgNow)
    )
    foreach ($i in $Items) { if ($i.channel -notin @('email', 'whatsapp')) { throw "Only email and WhatsApp are queued; $($i.channel) is sent in the session." } }
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    Invoke-WithQueueLock $ws {
        $queue = [Collections.Generic.List[object]]::new(); foreach ($q in Read-SendQueue $LaneDir) { $queue.Add($q) }
        $new = foreach ($i in $Items) {
            $dup = $queue | Where-Object { $_.key -eq $i.key -and $_.channel -eq $i.channel -and $_.file -eq $i.file }
            if ($dup -or (Test-InLog $LaneDir $i)) { continue }
            $i
        }
        foreach ($i in @($new)) {
            $day = if (Get-FirstFile $i.file) { $Now.Date.AddDays([int](Get-FollowUpDays $LaneDir)) } else { $Now.Date }
            $queue.Add([pscustomobject]@{ key = $i.key; folder = $i.folder; channel = $i.channel; file = $i.file; due = $day.AddHours($script:StartHour).ToString('s'); note = '' })
        }
        if (@($new).Count) { Write-SendQueue $LaneDir $queue; Update-SendPlan -WorkspaceDir $ws -Now $Now }
        @($new).Count
    }
}

function Get-PickOrder([string]$LaneDir) {
    # Per prospect key: the pick batch date and rank, from the 'selected' status row (reason 'rank <n>').
    $pick = @{}
    try { $log = @(Get-StatusLog $LaneDir) } catch { $log = @() }
    foreach ($l in $log) {
        if ($l.to -ne 'selected') { continue }
        $rank = if ($l.reason -match '^rank (\d+)') { [int]$Matches[1] } else { $null }
        $pick[$l.key] = @{ Batch = "$($l.time)".Substring(0, [Math]::Min(10, "$($l.time)".Length)); Rank = $rank }
    }
    $pick
}

function Update-SendPlan {
    # Plans the due of every unsent, unpinned email and WhatsApp row across all lanes, from today. Per day: the cap, less what
    # went today; follow-ups first (earliest due first, at most FollowUpCap); then first contacts, equal shares between the lanes
    # with items left (a lane's unused share goes to the others), each lane in the engine's order (pick batch, then rank; no rank
    # row last, then key). A row with note 'pinned' keeps its due and counts toward its day. What does not fit goes to later days.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow))
    Invoke-WithQueueLock $WorkspaceDir {
        $laneRows = [ordered]@{}; $plan = [Collections.Generic.List[object]]::new(); $pinW = @{}; $pinFu = @{}
        $today = $Now.Date
        foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
            $rows = @(Read-SendQueue $lane.FullName)
            if (-not $rows.Count) { continue }
            $laneRows[$lane.FullName] = $rows
            $pick = Get-PickOrder $lane.FullName
            $days = Get-FollowUpDays $lane.FullName
            $atOnce = (Get-SendSchedule $lane.FullName) -eq 'now'
            $idx = 0
            foreach ($r in $rows) {
                $idx++
                if (Test-InLog $lane.FullName $r) { continue }
                $w = Get-RowWeight $lane.FullName $r
                $fu = Get-FirstFile $r.file
                $due = [datetime]$r.due
                if ($r.note -eq 'pinned') {
                    $k = ([datetime]::new([Math]::Max($due.Date.Ticks, $today.Ticks))).ToString('yyyy-MM-dd')
                    $pinW[$k] += $w; if ($fu) { $pinFu[$k] += $w }
                    continue
                }
                $natural = $null; $logged = $false
                if ($fu) {
                    $first = Get-LastSend $lane.FullName $r.channel $r.key $fu
                    if ($first -and $null -ne $days) { $natural = ([datetime]$first.time).AddDays($days); $logged = $true } else { $natural = $due }
                }
                $p = $pick[$r.key]
                $plan.Add([pscustomobject]@{
                    Lane = $lane.FullName; Row = $r; W = $w; Fu = [bool]$fu; Natural = $natural; Logged = $logged; AtOnce = $atOnce
                    NoRank = [int]($null -eq $p -or $null -eq $p.Rank); Batch = $(if ($p) { $p.Batch } else { '' }); Rank = $(if ($p -and $null -ne $p.Rank) { $p.Rank } else { 0 }); Idx = $idx
                })
            }
        }
        # Follow-ups wait for their natural day; first contacts queue per lane in the engine's order.
        $fups = [Collections.Generic.List[object]]::new()
        foreach ($f in @($plan | Where-Object Fu | Sort-Object { $_.Natural }, { $_.Row.key }, Idx)) { $fups.Add($f) }
        $perLane = [ordered]@{}
        foreach ($g in @($plan | Where-Object { -not $_.Fu } | Group-Object Lane)) {
            $qq = [Collections.Generic.Queue[object]]::new()
            foreach ($x in @($g.Group | Sort-Object NoRank, Batch, Rank, { $_.Row.key }, Idx)) { $qq.Enqueue($x) }
            $perLane[$g.Name] = $qq
        }
        $sent = Get-SentToday $WorkspaceDir
        $sentFu = 0; $sgToday = (Get-SgNow).ToString('yyyy-MM-dd')
        foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
            foreach ($ch in 'email', 'whatsapp') {
                $sentFu += @(Read-SendLog $lane.FullName $ch | Where-Object { $_.result -eq 'attempting' -and $_.time.StartsWith($sgToday) -and "$($_.file)" -match '(^|[\\/])(email-\d+|whatsapp2(-\d+)?)\.txt$' }).Count
            }
        }
        for ($i = 0; $i -lt 366 -and ($fups.Count -or @($perLane.Values | Where-Object Count).Count); $i++) {
            $day = $today.AddDays($i); $k = $day.ToString('yyyy-MM-dd'); $win = Get-Window $day $Now
            $free = $script:DailyCap - [int]$pinW[$k]; $fuFree = $script:FollowUpCap - [int]$pinFu[$k]
            if ($i -eq 0) { $free -= $sent; $fuFree -= $sentFu; if ($win[0] -ge $win[1]) { $free = 0 } }
            $placed = [Collections.Generic.List[object]]::new()
            foreach ($f in @($fups)) {
                if ($f.Natural.Date -gt $day -or $f.W -gt $free -or $f.W -gt $fuFree) { continue }
                $placed.Add($f); $fups.Remove($f) | Out-Null; $free -= $f.W; $fuFree -= $f.W
            }
            $active = [Collections.Generic.List[string]]::new(); foreach ($n in $perLane.Keys) { if ($perLane[$n].Count) { $active.Add($n) } }
            $turn = if ($active.Count) { $i % $active.Count } else { 0 }
            while ($free -gt 0 -and $active.Count) {
                $drop = @()
                for ($j = 0; $j -lt $active.Count -and $free -gt 0; $j++) {
                    $n = $active[($turn + $j) % $active.Count]; $qq = $perLane[$n]
                    if (-not $qq.Count -or $qq.Peek().W -gt $free) { $drop += $n; continue }
                    $x = $qq.Dequeue(); $placed.Add($x); $free -= $x.W
                    if (-not $qq.Count) { $drop += $n }
                }
                foreach ($n in $drop) { $active.Remove($n) | Out-Null }
                $turn = 0
            }
            # Times: a logged follow-up already due keeps now, or its own time on its day; a now lane sends today at once; the rest are random, in priority order.
            $random = [Collections.Generic.List[object]]::new()
            foreach ($x in $placed) {
                if ($x.Logged -and $i -eq 0 -and $x.Natural -le $win[0]) { $x.Row.due = $win[0].ToString('s') }
                elseif ($x.Logged -and $x.Natural.Date -eq $day -and $x.Natural -ge $win[0] -and $x.Natural -lt $win[1]) { $x.Row.due = $x.Natural.ToString('s') }
                elseif ($x.AtOnce -and $i -eq 0) { $x.Row.due = $win[0].ToString('s') }
                else { $random.Add($x) }
            }
            $times = @(Get-RandomTimes $random.Count $win[0] $win[1])
            for ($t = 0; $t -lt $random.Count; $t++) { $random[$t].Row.due = $times[$t].ToString('s') }
        }
        foreach ($l in $laneRows.Keys) { Write-SendQueue $l $laneRows[$l] }
    }
}

function Invoke-DueSends {
    # Sends every queued item that is due, rechecking the cap before each. Called every 10 minutes by the
    # scheduled task. A send-stop file in the workspace sends nothing (R4). Returns one line per item handled.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [scriptblock]$EmailCaller, [scriptblock]$WhatsAppCaller
    )
    if (Test-Path -LiteralPath (Join-Path $WorkspaceDir 'send-stop')) { return 'stopped: send-stop file is present' }
    # Re-plan once a day, before the first send of the day.
    $marker = Join-Path $WorkspaceDir 'send-plan.day'; $today = $Now.ToString('yyyy-MM-dd')
    if (-not (Test-Path -LiteralPath $marker) -or (Get-Content -LiteralPath $marker -Raw).Trim() -ne $today) {
        Update-SendPlan -WorkspaceDir $WorkspaceDir -Now $Now
        Set-Content -LiteralPath $marker -Value $today
    }
    # At most one send per run (every 10 minutes) from random lanes, so overdue items still go out spread apart; now lanes send all due.
    $script:SentThisRun = $false
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        Invoke-WithQueueLock $WorkspaceDir { Invoke-LaneDue $WorkspaceDir $lane $Now $EmailCaller $WhatsAppCaller }
    }
}

function Invoke-LaneDue($WorkspaceDir, $lane, [datetime]$Now, $EmailCaller, $WhatsAppCaller) {
    # One lane's due sends and the queue rewrite, inside the queue lock. Returns one line per item handled.
    & {
        $queue = @(Read-SendQueue $lane.FullName)
        if (-not $queue.Count) { return }
        $atOnce = (Get-SendSchedule $lane.FullName) -eq 'now'
        $keep = foreach ($q in $queue) {
            if (Test-InLog $lane.FullName $q) { continue }   # already went: drop it from the queue
            $firstFile = Get-FirstFile $q.file
            if ($firstFile) {
                # Email 2 (WhatsApp 2) is due follow_up_days after Email 1's (WhatsApp 1's) logged send; with no such row it is not due yet.
                $first = Get-LastSend $lane.FullName $q.channel $q.key $firstFile; $days = Get-FollowUpDays $lane.FullName
                if (-not $first -or $null -eq $days) { $q; continue }
                $at = ([datetime]$first.time).AddDays($days)
                if ($at -gt [datetime]$q.due) { $q.due = $at.ToString('s') }
            }
            if ([datetime]$q.due -gt $Now -or ($script:SentThisRun -and -not $atOnce)) { $q; continue }
            if ((Get-SentToday $WorkspaceDir) + (Get-RowWeight $lane.FullName $q) -gt $script:DailyCap -or $Now.Hour -ge $script:EndHour) {
                $w = Get-Window $Now.Date.AddDays(1) $Now
                $q.due = (Get-RandomTimes 1 $w[0] $w[1])[0].ToString('s'); $q; "moved to tomorrow: $($q.key) $($q.channel)"; continue
            }
            $file = Join-Path $lane.FullName "prospects/$($q.folder)/$($q.file)"
            try {
                $p = @{ LaneDir = $lane.FullName; Key = $q.key; Folder = $q.folder; File = $file }
                $r = if ($q.channel -eq 'email') {
                    if ($EmailCaller) { $p.Caller = $EmailCaller }; Send-OutreachEmail @p
                } else {
                    if ($WhatsAppCaller) { $p.Caller = $WhatsAppCaller }; Send-OutreachWhatsApp @p
                }
                if (-not $atOnce) { $script:SentThisRun = $true }
                "$r`: $($q.key) $($q.channel)"
            } catch {
                $q.note = $_.Exception.Message; $q; "not sent: $($q.key) $($q.channel): $($q.note)"
            }
        }
        $rows = @($keep | Where-Object { $_ -isnot [string] })
        $keep | Where-Object { $_ -is [string] }
        Write-SendQueue $lane.FullName $rows
    }
}

Export-ModuleMember -Function Read-SendQueue, Add-ToSendQueue, Invoke-DueSends, Update-SendPlan
