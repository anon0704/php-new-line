# The lane's send-queue.csv: today's emails and WhatsApps at random times between 9:00 and 20:00
# Singapore time, within the shared daily cap (U4). The queue only says when; the send log says what went.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-Email.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')

$script:DailyCap = Get-DailyCap
$script:StartHour = 9
$script:EndHour = 20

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

function Test-InLog([string]$LaneDir, $Row) {
    [bool](Read-SendLog $LaneDir $Row.channel | Where-Object key -EQ $Row.key | Where-Object result -NE 'failed')
}

function Add-ToSendQueue {
    # Queues items (key, folder, channel, file) for email or WhatsApp. Skips any already queued or sent on that channel.
    # Fills today's remaining cap at random times (now, for a send_schedule: now lane); the rest go to later days, 27 a day.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][object[]]$Items,
        [datetime]$Now = (Get-SgNow)
    )
    $queue = [Collections.Generic.List[object]]::new(); foreach ($q in Read-SendQueue $LaneDir) { $queue.Add($q) }
    $new = foreach ($i in $Items) {
        if ($i.channel -notin @('email', 'whatsapp')) { throw "Only email and WhatsApp are queued; $($i.channel) is sent in the session." }
        $dup = $queue | Where-Object { $_.key -eq $i.key -and $_.channel -eq $i.channel }
        if ($dup -or (Test-InLog $LaneDir $i)) { continue }
        $i
    }
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    $day = $Now.Date
    $free = $script:DailyCap - (Get-SentToday $ws) - @(Get-PendingFor $ws $day).Count
    if ((Get-Window $day $Now)[0] -ge (Get-Window $day $Now)[1]) { $free = 0 }
    $left = @($new)
    while ($left.Count) {
        $take = [Math]::Max(0, [Math]::Min($free, $left.Count))
        if ($take) {
            $w = Get-Window $day $Now
            $times = if ((Get-SendSchedule $LaneDir) -eq 'now' -and $day -eq $Now.Date) { @(1..$take | ForEach-Object { $w[0] }) } else { Get-RandomTimes $take $w[0] $w[1] }
            for ($n = 0; $n -lt $take; $n++) {
                $i = $left[$n]
                $queue.Add([pscustomobject]@{ key = $i.key; folder = $i.folder; channel = $i.channel; file = $i.file; due = $times[$n].ToString('s'); note = '' })
            }
            $left = @($left | Select-Object -Skip $take)
        }
        $day = $day.AddDays(1)
        $free = $script:DailyCap - @(Get-PendingFor $ws $day -Extra $queue).Count
    }
    Write-SendQueue $LaneDir $queue
    @($new).Count
}

function Get-PendingFor {
    # Queued items due on a day, across every lane (plus rows not yet written, for the lane being filled).
    param([string]$WorkspaceDir, [datetime]$Day, $Extra = @())
    $d = $Day.ToString('yyyy-MM-dd')
    $rows = foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        Read-SendQueue $lane.FullName | Where-Object { -not (Test-InLog $lane.FullName $_) }
    }
    @(@($rows) + @($Extra) | Where-Object { $_ -and $_.due.StartsWith($d) } | Sort-Object key, channel, due -Unique)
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
            if ([datetime]$q.due -gt $Now -or ($sentThisRun -and -not $atOnce)) { $q; continue }
            if ((Get-SentToday $WorkspaceDir) -ge $script:DailyCap -or $Now.Hour -ge $script:EndHour) {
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
