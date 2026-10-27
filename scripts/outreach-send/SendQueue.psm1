# The lane's send-queue.csv: today's emails and WhatsApps at random times between 9:00 and 20:00
# Singapore time, within the shared daily cap (U4). The queue only says when; the send log says what went.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-Email.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')

$script:DailyCap = Get-DailyCap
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
    # Each goes on the first day, from today, with room for its weight in the cap, at a random time (now, for a send_schedule: now lane).
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][object[]]$Items,
        [datetime]$Now = (Get-SgNow)
    )
    $queue = [Collections.Generic.List[object]]::new(); foreach ($q in Read-SendQueue $LaneDir) { $queue.Add($q) }
    $new = foreach ($i in $Items) {
        if ($i.channel -notin @('email', 'whatsapp')) { throw "Only email and WhatsApp are queued; $($i.channel) is sent in the session." }
        $dup = $queue | Where-Object { $_.key -eq $i.key -and $_.channel -eq $i.channel -and $_.file -eq $i.file }
        if ($dup -or (Test-InLog $LaneDir $i)) { continue }
        $i
    }
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    foreach ($i in @($new)) {
        $w = Get-RowWeight $LaneDir $i
        $day = if (Get-FirstFile $i.file) { $Now.Date.AddDays([int](Get-FollowUpDays $LaneDir)) } else { $Now.Date }
        while ($true) {
            $win = Get-Window $day $Now
            $free = $script:DailyCap - (Get-PendingWeight $ws $day -ExtraLane $LaneDir -Extra $queue)
            if ($day -eq $Now.Date) { $free -= Get-SentToday $ws; if ($win[0] -ge $win[1]) { $free = 0 } }
            if ($free -ge $w) { break }
            $day = $day.AddDays(1)
        }
        $queue.Add([pscustomobject]@{ key = $i.key; folder = $i.folder; channel = $i.channel; file = $i.file; due = $(if ((Get-SendSchedule $LaneDir) -eq 'now' -and $day -eq $Now.Date) { $win[0] } else { (Get-RandomTimes 1 $win[0] $win[1])[0] }).ToString('s'); note = '' })
    }
    Write-SendQueue $LaneDir $queue
    @($new).Count
}

function Get-PendingWeight {
    # Cap places reserved by queued items due on a day, across every lane (plus $Extra, the rows not yet
    # written for $ExtraLane, the lane being filled).
    param([string]$WorkspaceDir, [datetime]$Day, [string]$ExtraLane = '', $Extra = @())
    $d = $Day.ToString('yyyy-MM-dd')
    $n = 0; $seen = @{}
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $rows = @(Read-SendQueue $lane.FullName) + @(if ($lane.FullName -eq (Get-Item -LiteralPath $ExtraLane -ErrorAction SilentlyContinue).FullName) { $Extra })
        foreach ($r in $rows) {
            $id = "$($lane.FullName)|$($r.key)|$($r.channel)|$($r.file)"
            if (-not $r.due.StartsWith($d) -or $seen[$id] -or (Test-InLog $lane.FullName $r)) { continue }
            $seen[$id] = $true; $n += Get-RowWeight $lane.FullName $r
        }
    }
    $n
}

function Invoke-DueSends {
    # Sends every queued item that is due, rechecking the cap before each. Called every 10 minutes by the
    # scheduled task. A send-stop file in the workspace sends nothing (R4). Returns one line per item handled.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [scriptblock]$EmailCaller, [scriptblock]$WhatsAppCaller
    )
    if (Test-Path -LiteralPath (Join-Path $WorkspaceDir 'send-stop')) { return 'stopped: send-stop file is present' }
    # At most one send per run (every 10 minutes) from random lanes, so overdue items still go out spread apart; now lanes send all due.
    $sentThisRun = $false
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $queue = @(Read-SendQueue $lane.FullName)
        if (-not $queue.Count) { continue }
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
            if ([datetime]$q.due -gt $Now -or ($sentThisRun -and -not $atOnce)) { $q; continue }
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
                if (-not $atOnce) { $sentThisRun = $true }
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

Export-ModuleMember -Function Read-SendQueue, Add-ToSendQueue, Invoke-DueSends
