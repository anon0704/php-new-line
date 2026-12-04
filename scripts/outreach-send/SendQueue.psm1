# The lane's send-queue.csv: today's emails and WhatsApps at random times between 8:00 and 20:00
# Singapore time, within the shared daily cap (U4). The queue only says when; the send log says what went.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-Email.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot '..\chain\Chain.psm1') -DisableNameChecking

$script:FollowUpCap = 7   # of the daily cap, at most this many are follow-ups (Email 2 / WhatsApp 2)
$script:HeldLocks = @{}
$script:StartHour = 8
$script:EndHour = 20
$script:RunMinutes = 10   # the scheduled task's interval
$script:MaxPerRun = 3     # per channel, when catching up
$script:FollowUp = @{ 'email-([2-9]|\d\d+)\.txt$' = 'email.txt'; 'whatsapp2\.txt$' = 'whatsapp.txt' }   # Email 2 / WhatsApp 2: due follow_up_days after the first's logged send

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

function Get-FirstSend([string]$LaneDir, $Row, [string]$First) {
    # The last log row of the message a follow-up follows; a first email may be written email-1.txt.
    $r = Get-LastSend $LaneDir $Row.channel $Row.key $First
    if (-not $r -and $First -eq 'email.txt') { $r = Get-LastSend $LaneDir email $Row.key 'email-1.txt' }
    $r
}

function Get-OfflinePath([string]$WorkspaceDir) { Join-Path $WorkspaceDir 'whatsapp-offline' }   # present while the WhatsApp gateway session cannot send

function Update-WhatsAppState([string]$WorkspaceDir, [scriptblock]$Caller) {
    $state = try { "$(& $Caller)" } catch { 'unreachable' }
    # Written, not deleted: a deleted file can persist on the synced drive. A write that fails never holds back the emails.
    try { Set-Content -LiteralPath (Get-OfflinePath $WorkspaceDir) -Value $state -ErrorAction Stop } catch { Write-Warning "WhatsApp state not written: $_" }
}

function Test-WhatsAppOffline([string]$WorkspaceDir) {
    $p = Get-OfflinePath $WorkspaceDir
    (Test-Path -LiteralPath $p) -and "$(Get-Content -LiteralPath $p -Raw)".Trim() -ne 'WORKING'
}

function Get-RowFile([string]$LaneDir, $Row) { Join-Path $LaneDir "prospects/$($Row.folder)/$($Row.file)" }

function Get-RowFiles([string]$LaneDir, $Row) {
    # The row's outbox file; for a WhatsApp, every one of its messages.
    if ($Row.channel -eq 'whatsapp') { Get-WhatsAppMessages (Get-RowFile $LaneDir $Row) } else { @(Get-RowFile $LaneDir $Row) }
}

function Get-RowPackFault([string]$LaneDir, $Row) {
    # '' or the first pack fault in the row's outbox file(s). Such a row waits like a no-arm row until the file is fixed.
    if ($Row.channel -notin 'email', 'whatsapp') { return '' }
    foreach ($f in Get-RowFiles $LaneDir $Row) { $fault = Get-PackFault $f; if ($fault) { return $fault } }
    ''
}

function Get-RowWeight([string]$LaneDir, $Row) {
    # Places in the daily cap the row will use: 1, or a WhatsApp's unsent messages not yet attempted today (a retry uses none).
    if ($Row.channel -eq 'portal') { return 0 }   # portal items are not capped
    if ($Row.channel -ne 'whatsapp') { return 1 }
    $unsent = @(Get-UnsentWhatsApp $LaneDir $Row.key (Get-RowFile $LaneDir $Row))
    if (-not $unsent.Count) { return 1 }
    @($unsent | Where-Object { -not (Test-AttemptedToday $LaneDir whatsapp $Row.key $_) }).Count
}

function Test-InLog([string]$LaneDir, $Row) {
    # Already went: a log row that did not fail, for every one of a WhatsApp's messages.
    foreach ($f in Get-RowFiles $LaneDir $Row) {
        $last = Get-LastSend $LaneDir $Row.channel $Row.key $f
        if (-not $last -or $last.result -eq 'failed') { return $false }
    }
    $true
}

function Get-LatestApprovals([string]$LaneDir) {
    # approvals.csv's latest row per item.
    $latest = @{}; $p = Join-Path $LaneDir 'approvals.csv'
    if (Test-Path -LiteralPath $p) { foreach ($r in Import-Csv -LiteralPath $p) { $latest[$r.item] = $r } }
    $latest
}

function Test-Approved([string]$LaneDir, $Row, [hashtable]$Latest) {
    # Approved to send: for the row's file (every message of a WhatsApp), the latest approvals.csv row is 'approved' at the file's current version.
    foreach ($f in Get-RowFiles $LaneDir $Row) {
        if (-not (Test-Path -LiteralPath $f)) { return $false }
        $ref = try { Get-ApprovalRef $LaneDir $f } catch { return $false }
        $last = $Latest[$ref.item]
        if (-not $last -or $last.decision -ne 'approved' -or $last.version -ne $ref.version) { return $false }
    }
    $true
}

$script:HookPauseAt = 3

function Get-HookPause([string]$LaneDir) {
    # Reported WhatsApp blocks and reports on B- companies, against HookPauseAt.
    $arms = Get-HookArms $LaneDir
    $n = @(Get-HookIncident $LaneDir | Where-Object { $_.channel -eq 'whatsapp' -and $arms[$_.key] -ceq 'B-' }).Count
    [pscustomobject]@{ Count = $n; Limit = $script:HookPauseAt; Paused = $n -ge $script:HookPauseAt }
}

function Test-HookPaused([string]$LaneDir, $Row, [hashtable]$ArmOf) {
    # A B- WhatsApp row waits while Get-HookPause says paused.
    $Row.channel -eq 'whatsapp' -and $ArmOf[$Row.key] -ceq 'B-' -and (Get-HookPause $LaneDir).Paused
}

function Get-StoppedChannels([string]$LaneDir) { @(Get-OpenSends $LaneDir email, whatsapp | ForEach-Object Channel) }   # an unknown send stops its lane's channel

function Get-RowHold([string]$LaneDir, $Row, [hashtable]$ArmOf, [string[]]$Stopped) {
    # '' or why the row cannot be counted on to go. A held row waits in the queue: no room in the plan, no place in an estimate.
    if (Test-HookPaused $LaneDir $Row $ArmOf) { return 'hook paused' }
    if ($Row.channel -ne 'portal' -and -not (Test-HookArm $ArmOf[$Row.key])) { return 'no hook arm' }
    if ($Row.channel -in $Stopped) { return 'unresolved send' }
    if ($Row.channel -eq 'whatsapp' -and (Test-WhatsAppOffline (Split-Path (Split-Path $LaneDir -Parent) -Parent))) { return 'whatsapp offline' }
    $fault = Get-RowPackFault $LaneDir $Row
    if ($fault) { return "pack fault: $fault" }
    if ($Row.channel -ne 'portal' -and $Row.note -and $Row.note -ne 'pinned') { return "refused: $($Row.note)" }
    ''
}

function Test-AwaitingFirst([string]$LaneDir, $Row) {
    # An Email 2 or WhatsApp 2 whose first has not gone: not due yet.
    $first = Get-FirstFile $Row.file
    $first -and (Get-FirstSend $LaneDir $Row $first).result -ne 'sent'
}

function Get-ArmOrder($Items) {
    # Items (each with an Arm) taken in turn by hook arm, each taking its Get-HookArmWeight places per turn (A, B+, B-, A, ... at
    # equal weights); an arm with none left is skipped and each arm keeps its own order. Items with no valid arm (refused at send) come last.
    $q = [ordered]@{}; foreach ($a in @(Get-HookArmList) + '') { $q[$a] = [Collections.Generic.Queue[object]]::new() }
    foreach ($x in $Items) { $q[$(if (Test-HookArm $x.Arm) { $x.Arm } else { '' })].Enqueue($x) }
    while (@($q.Values | Where-Object Count).Count) {
        foreach ($a in @(Get-HookArmList)) { for ($n = 0; $n -lt (Get-HookArmWeight $a) -and $q[$a].Count; $n++) { $q[$a].Dequeue() } }
        if (-not @(Get-HookArmList | Where-Object { $q[$_].Count }).Count) { while ($q[''].Count) { $q[''].Dequeue() } }
    }
}

function Get-UnapprovedItems {
    # The items (key, folder, channel, file) not yet sent or unknown in the log that Test-Approved rejects as they now stand.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][object[]]$Items)
    $latest = Get-LatestApprovals $LaneDir
    @($Items | Where-Object { -not (Test-InLog $LaneDir $_) -and -not (Test-Approved $LaneDir $_ $latest) })
}

function Get-QueueFault([string]$LaneDir, $Item) {
    # '' or why a queued email or WhatsApp would wait for ever.
    if ($Item.channel -eq 'portal') { return '' }
    if ((Split-Path $Item.file -Leaf) -match '^whatsapp2?-([2-9]|\d\d+)\.txt$') { return 'a further message goes with its first; queue only the first' }
    $company = Get-Company $LaneDir $Item.key
    if (-not $company) { return "'$($Item.key)' is not a key in prospects.csv" }
    if (-not (Test-HookArm $company.hook_arm)) { return 'the company has no hook arm (run Set-HookArm.ps1 first)' }
    try { foreach ($f in Get-RowFiles $LaneDir $Item) { $to = (Read-Outbox $f).To; if ($Item.channel -eq 'whatsapp') { ConvertTo-ChatId $to | Out-Null } } }
    catch { return $_.Exception.Message }
    ''
}

function Add-ToSendQueue {
    # Queues items (key, folder, channel, file) for email or WhatsApp. Skips any already queued or sent on that channel.
    # Each gets a provisional due (a follow-up: follow_up_days ahead), then Update-SendPlan plans every unsent row.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][object[]]$Items,
        [datetime]$Now = (Get-SgNow)
    )
    foreach ($i in $Items) { if ($i.channel -notin @('email', 'whatsapp', 'portal')) { throw "Only email, WhatsApp and portal are queued; $($i.channel) is sent in the session." } }
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    Invoke-WithQueueLock $ws {
        $queue = [Collections.Generic.List[object]]::new(); foreach ($q in Read-SendQueue $LaneDir) { $queue.Add($q) }
        $new = foreach ($i in $Items) {
            $dup = $queue | Where-Object { $_.key -eq $i.key -and $_.channel -eq $i.channel -and $_.file -eq $i.file }
            if ($dup -or (Test-InLog $LaneDir $i)) { continue }
            $i
        }
        $latest = Get-LatestApprovals $LaneDir
        $unapproved = @($new | Where-Object { -not (Test-Approved $LaneDir $_ $latest) } | ForEach-Object { "$($_.folder)/$($_.file)" })
        if ($unapproved) { throw "Not approved in approvals.csv: $($unapproved -join ', ')" }
        $bad = @(); $new = @(foreach ($i in @($new)) { $why = Get-QueueFault $LaneDir $i; if ($why) { $bad += "$($i.folder)/$($i.file): $why" } else { $i } })
        foreach ($i in @($new)) {
            $day = if (Get-FirstFile $i.file) { $Now.Date.AddDays([int](Get-FollowUpDays $LaneDir)) } else { $Now.Date }
            # A portal row has no due until the planner gives a portal-only company a day.
            $due = if ($i.channel -eq 'portal') { '' } else { $day.AddHours($script:StartHour).ToString('s') }
            $queue.Add([pscustomobject]@{ key = $i.key; folder = $i.folder; channel = $i.channel; file = $i.file; due = $due; note = '' })
        }
        if (@($new).Count) { Write-SendQueue $LaneDir $queue; Update-SendPlan -WorkspaceDir $ws -Now $Now }
        if ($bad) { throw "Queued $(@($new).Count). Not queued, these could never be sent: $($bad -join '; ')" }
        @($new).Count
    }
}

function Test-PortalOnly([string]$LaneDir, [string]$Key, $Rows) {
    # A company with no queued or logged email or WhatsApp: its portal application takes a first-contact slot itself.
    if (@($Rows | Where-Object { $_.key -eq $Key -and $_.channel -in 'email', 'whatsapp' }).Count) { return $false }
    foreach ($ch in 'email', 'whatsapp') { if (@(Read-SendLog $LaneDir $ch | Where-Object key -EQ $Key).Count) { return $false } }
    $true
}

function Get-SentFollowUpsToday([string]$WorkspaceDir) {
    $sgToday = (Get-SgNow).ToString('yyyy-MM-dd'); $n = 0
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($ch in 'email', 'whatsapp') {
            $n += @(Read-SendLog $lane.FullName $ch | Where-Object { $_.result -eq 'attempting' -and $_.time.StartsWith($sgToday) -and "$($_.file)" -match '(^|[\\/])(email-([2-9]|\d\d+)|whatsapp2(-\d+)?)\.txt$' } | Group-Object key, file).Count
        }
    }
    $n
}

function Get-RowId([string]$LaneDir, $Row) { "$LaneDir|$($Row.key)|$($Row.channel)|$($Row.file)" }

function Get-DayLoad {
    # Places and follow-ups already taken on a day: pinned rows due then, plus what went today when the day is today.
    param([string]$WorkspaceDir, [datetime]$Day, [datetime]$Now, [string[]]$Exclude = @())
    $w = 0; $fu = 0; $today = $Now.Date; $Day = $Day.Date
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $rows = @(Read-SendQueue $lane.FullName)
        foreach ($r in $rows) {
            if ($r.note -ne 'pinned' -or -not $r.due -or $Exclude -contains (Get-RowId $lane.FullName $r) -or (Test-InLog $lane.FullName $r)) { continue }
            if ($r.channel -eq 'portal' -and -not (Test-PortalOnly $lane.FullName $r.key $rows)) { continue }
            $d = [datetime]::new([Math]::Max(([datetime]$r.due).Date.Ticks, $today.Ticks))
            if ($d -ne $Day) { continue }
            $rw = Get-RowWeight $lane.FullName $r; $w += $rw; if (Get-FirstFile $r.file) { $fu += $rw }
        }
    }
    if ($Day -eq $today) { $w += Get-SentToday $WorkspaceDir; $fu += Get-SentFollowUpsToday $WorkspaceDir }
    @{ W = $w; Fu = $fu }
}

function Get-SendForecast {
    # The one estimate: capped sends logged today, the cap places of rows that can go today (due today or earlier, not held, not
    # awaiting a first send), those due later, those awaiting a first send, and the held rows. Projected is what today will reach, within what the runs left can send. -Lane limits the queues read.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow), [string[]]$Lane)
    $ready = 0; $later = 0; $waiting = 0; $held = [Collections.Generic.List[object]]::new(); $rows = @{}; $tomorrow = $Now.Date.AddDays(1)
    $waRoom = Get-WhatsAppRoom $WorkspaceDir $Now; $wa = 0   # $wa: the queued places that are WhatsApp
    foreach ($dir in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue | Where-Object { $null -eq $Lane -or $_.Name -in $Lane }) {
        $armOf = Get-HookArms $dir.FullName; $stopped = Get-StoppedChannels $dir.FullName
        foreach ($r in @(Read-SendQueue $dir.FullName)) {
            if ($r.channel -notin 'email', 'whatsapp' -or (Test-InLog $dir.FullName $r)) { continue }
            $why = Get-RowHold $dir.FullName $r $armOf $stopped
            if ($why) { $held.Add([pscustomobject]@{ Lane = $dir.Name; Key = $r.key; Channel = $r.channel; Why = $why }); continue }
            $w = Get-RowWeight $dir.FullName $r
            $isWa = $r.channel -eq 'whatsapp'; if ($isWa) { $wa += $w }
            if (Test-AwaitingFirst $dir.FullName $r) { $waiting += $w }
            elseif (($r.due -and [datetime]$r.due -ge $tomorrow) -or ($isWa -and $w -gt $waRoom)) { $later += $w }
            else { $ready += $w; $rows[$r.channel]++; if ($isWa) { $waRoom -= $w } }
        }
    }
    $sent = Get-SentToday $WorkspaceDir; $cap = Get-DailyCap $Now $WorkspaceDir
    $room = if (Test-SendWindowOpen $Now) { (Get-RunsLeft $Now) * $script:MaxPerRun * 2 } else { 0 }   # email and WhatsApp
    [pscustomobject]@{ Cap = $cap; Sent = $sent; Ready = $ready; Later = $later; Waiting = $waiting; Queued = $ready + $later + $waiting; Projected = [Math]::Max($sent, [Math]::Min($cap, $sent + [Math]::Min($ready, $room))); ReadyRows = $rows; WhatsApp = $wa; Held = $held.ToArray() }
}

function Get-DayTotal {
    # Sent today plus the rows that can go today. -Depth: the rows queued for any day that are not held, and no sends: the queue the
    # loop's -QueueTarget is measured against. During a WhatsApp warm-up its WhatsApps drain too slowly to count there.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow), [switch]$Depth)
    $f = Get-SendForecast -WorkspaceDir $WorkspaceDir -Now $Now
    if (-not $Depth) { return $f.Sent + $f.Ready }
    if (Get-WhatsAppRamp $WorkspaceDir) { $f.Queued - $f.WhatsApp } else { $f.Queued }
}
function Test-SendWindowOpen([datetime]$Now = (Get-SgNow)) { $Now.Hour -lt $script:EndHour }   # today's end hour is still ahead

function Get-RefusedItems {
    # Queued email and WhatsApp rows held for a pack fault, for the owner's ping: company, channel and the reason without the file path.
    param([Parameter(Mandatory)][string]$WorkspaceDir)
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($r in @(Read-SendQueue $lane.FullName)) {
            $fault = Get-RowPackFault $lane.FullName $r
            if ($fault) { [pscustomobject]@{ Lane = $lane.Name; Key = $r.key; Company = (Get-Company $lane.FullName $r.key).name; Channel = $r.channel; Reason = $fault } }
        }
    }
}

function Assert-DayHasRoom([string]$WorkspaceDir, [datetime]$Day, [datetime]$Now, [string[]]$Exclude, [int]$AddW, [int]$AddFu) {
    $load = Get-DayLoad -WorkspaceDir $WorkspaceDir -Day $Day -Now $Now -Exclude $Exclude
    $d = $Day.ToString('yyyy-MM-dd')
    $days = Get-SendDays $WorkspaceDir   # with the places queued for the days from today until $Day
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($r in @(Read-SendQueue $lane.FullName)) {
            if ($r.channel -notin 'email', 'whatsapp' -or -not $r.due -or $Exclude -contains (Get-RowId $lane.FullName $r) -or (Test-InLog $lane.FullName $r)) { continue }
            $at = ([datetime]$r.due).Date; if ($at -ge $Now.Date -and $at -lt $Day.Date) { $days[$at.ToString('yyyy-MM-dd')] = [int]$days[$at.ToString('yyyy-MM-dd')] + (Get-RowWeight $lane.FullName $r) }
        }
    }
    $cap = Get-DailyCap $Day $WorkspaceDir $days
    if ($load.W + $AddW -gt $cap) { throw "Refused: $d is full ($($load.W) of $cap places taken, this item needs $AddW)." }
    if ($AddFu -and $load.Fu + $AddFu -gt $script:FollowUpCap) { throw "Refused: $d already has $($load.Fu) of $script:FollowUpCap follow-ups, this item needs $AddFu." }
}

function Find-QueueRow($Rows, $Key, $Channel, $File) { $Rows | Where-Object { $_.key -eq $Key -and $_.channel -eq $Channel -and $_.file -eq $File } | Select-Object -First 1 }

function Move-SendItem {
    # Moves one queued item to another day and pins it so a re-plan keeps it. Refuses when that day's cap or 7 follow-ups are taken.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Channel,
        [Parameter(Mandatory)][string]$File, [Parameter(Mandatory)][datetime]$To, [datetime]$Now = (Get-SgNow)
    )
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    Invoke-WithQueueLock $ws {
        $rows = @(Read-SendQueue $LaneDir)
        $row = Find-QueueRow $rows $Key $Channel $File
        if (-not $row) { throw "Refused: $Key $Channel $File is not in the queue." }
        if (Test-InLog $LaneDir $row) { throw "Refused: $Key $Channel $File has already gone." }
        if ($Channel -eq 'portal' -and -not (Test-PortalOnly $LaneDir $Key $rows)) { throw "Refused: a portal application follows its company's first email or WhatsApp; it has no day to move." }
        $day = $To.Date
        if ($day -lt $Now.Date) { throw "Refused: $($day.ToString('yyyy-MM-dd')) is in the past." }
        $win = Get-Window $day $Now
        if ($win[0] -ge $win[1]) { throw "Refused: no sending window is left on $($day.ToString('yyyy-MM-dd'))." }
        $w = Get-RowWeight $LaneDir $row; $fuW = if (Get-FirstFile $File) { $w } else { 0 }
        Assert-DayHasRoom $ws $day $Now @(Get-RowId $LaneDir $row) $w $fuW
        $row.due = (Get-RandomTimes 1 $win[0] $win[1])[0].ToString('s'); $row.note = 'pinned'
        Write-SendQueue $LaneDir $rows
        Update-SendPlan -WorkspaceDir $ws -Now $Now
        "moved: $Key $Channel to $($row.due)"
    }
}

function Switch-SendItems {
    # Swaps the days of two queued items (each: LaneDir, Key, Channel, File) and pins both. Refuses when either day would overflow.
    param([Parameter(Mandatory)]$First, [Parameter(Mandatory)]$Second, [datetime]$Now = (Get-SgNow))
    $ws = Split-Path (Split-Path $First.LaneDir -Parent) -Parent
    if ((Split-Path (Split-Path $Second.LaneDir -Parent) -Parent) -ne $ws) { throw 'Refused: the two items are in different workspaces.' }
    Invoke-WithQueueLock $ws {
        $laneRows = @{}; $found = @()
        foreach ($x in $First, $Second) {
            if (-not $laneRows.ContainsKey($x.LaneDir)) { $laneRows[$x.LaneDir] = @(Read-SendQueue $x.LaneDir) }
            $row = Find-QueueRow $laneRows[$x.LaneDir] $x.Key $x.Channel $x.File
            if (-not $row) { throw "Refused: $($x.Key) $($x.Channel) $($x.File) is not in the queue." }
            if (Test-InLog $x.LaneDir $row) { throw "Refused: $($x.Key) $($x.Channel) has already gone." }
            if (-not $row.due -or ($x.Channel -eq 'portal' -and -not (Test-PortalOnly $x.LaneDir $x.Key $laneRows[$x.LaneDir]))) { throw "Refused: $($x.Key) $($x.Channel) has no day to swap." }
            $found += , @{ Lane = $x.LaneDir; Row = $row; W = (Get-RowWeight $x.LaneDir $row); Fu = [bool](Get-FirstFile $x.File) }
        }
        $a = $found[0]; $b = $found[1]
        if ([object]::ReferenceEquals($a.Row, $b.Row)) { throw 'Refused: that is the same item twice.' }
        $exclude = @(Get-RowId $a.Lane $a.Row; Get-RowId $b.Lane $b.Row)
        $dayA = ([datetime]$a.Row.due).Date; $dayB = ([datetime]$b.Row.due).Date
        if ($dayA -lt $Now.Date) { $dayA = $Now.Date }; if ($dayB -lt $Now.Date) { $dayB = $Now.Date }
        if ($dayA -ne $dayB) {
            Assert-DayHasRoom $ws $dayB $Now $exclude $a.W $(if ($a.Fu) { $a.W } else { 0 })
            Assert-DayHasRoom $ws $dayA $Now $exclude $b.W $(if ($b.Fu) { $b.W } else { 0 })
        }
        $dueA = $a.Row.due; $a.Row.due = $b.Row.due; $b.Row.due = $dueA
        $a.Row.note = 'pinned'; $b.Row.note = 'pinned'
        foreach ($l in $laneRows.Keys) { Write-SendQueue $l $laneRows[$l] }
        Update-SendPlan -WorkspaceDir $ws -Now $Now
        "swapped: $($a.Row.key) $($a.Row.channel) and $($b.Row.key) $($b.Row.channel)"
    }
}

function Get-DuePortalItems {
    # Approved portal rows (as they now stand) the portal runner should submit now, across lanes. With an email or WhatsApp for the company (queued or logged)
    # the application is due once one of them is logged sent; a portal-only company is due on the day the planner gave it.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow))
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $rows = @(Read-SendQueue $lane.FullName)
        foreach ($r in $rows) {
            if ($r.channel -ne 'portal' -or (Test-InLog $lane.FullName $r) -or -not (Test-Approved $lane.FullName $r (Get-LatestApprovals $lane.FullName))) { continue }
            $due = if (Test-PortalOnly $lane.FullName $r.key $rows) { $r.due -and [datetime]$r.due -le $Now }
            else { [bool](@('email', 'whatsapp' | ForEach-Object { Read-SendLog $lane.FullName $_ } | Where-Object { $_.key -eq $r.key -and $_.result -eq 'sent' }).Count) }
            if ($due) { [pscustomobject]@{ LaneDir = $lane.FullName; key = $r.key; folder = $r.folder; channel = $r.channel; file = $r.file; due = $r.due } }
        }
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
    # row last, then key) taken in turn by hook arm (Get-ArmOrder), as are each day's random times. A row with note 'pinned' keeps
    # its due and counts toward its day. WhatsApps take no more than the warm-up allows a day. What does not fit goes to later days.
    # A row planned earlier keeps its time while it still falls on its day.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow))
    Invoke-WithQueueLock $WorkspaceDir {
        $laneRows = [ordered]@{}; $plan = [Collections.Generic.List[object]]::new(); $pinW = @{}; $pinFu = @{}; $pinWa = @{}
        $today = $Now.Date; $ramp = Get-WhatsAppRamp $WorkspaceDir
        foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
            $rows = @(Read-SendQueue $lane.FullName)
            if (-not $rows.Count) { continue }
            $laneRows[$lane.FullName] = $rows
            $pick = Get-PickOrder $lane.FullName
            $days = Get-FollowUpDays $lane.FullName
            $atOnce = (Get-SendSchedule $lane.FullName) -eq 'now'
            $armOf = Get-HookArms $lane.FullName; $stopped = Get-StoppedChannels $lane.FullName
            $idx = 0
            foreach ($r in $rows) {
                $idx++
                if (Test-InLog $lane.FullName $r) { continue }
                if ((Get-RowHold $lane.FullName $r $armOf $stopped) -or (Test-AwaitingFirst $lane.FullName $r)) { continue }   # waits in the queue, takes no day's room
                if ($r.channel -eq 'portal' -and -not (Test-PortalOnly $lane.FullName $r.key $rows)) { continue }   # follows its company's first send; no day of its own
                $w = Get-RowWeight $lane.FullName $r
                $fu = Get-FirstFile $r.file
                $due = if ($r.due) { [datetime]$r.due } else { $today }
                if ($r.note -eq 'pinned') {
                    $k = ([datetime]::new([Math]::Max($due.Date.Ticks, $today.Ticks))).ToString('yyyy-MM-dd')
                    $pinW[$k] += $w; if ($fu) { $pinFu[$k] += $w }; if ($r.channel -eq 'whatsapp') { $pinWa[$k] += $w }
                    continue
                }
                $natural = $null; $logged = $false
                if ($fu) {
                    $first = Get-FirstSend $lane.FullName $r $fu
                    if ($first -and $null -ne $days) { $natural = ([datetime]$first.time).AddDays($days); $logged = $true } else { $natural = $due }
                }
                $p = $pick[$r.key]
                $plan.Add([pscustomobject]@{
                    Lane = $lane.FullName; Row = $r; Arm = $armOf[$r.key]; W = $w; Wa = $r.channel -eq 'whatsapp'; Fu = [bool]$fu; Natural = $natural; Logged = $logged; AtOnce = $atOnce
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
            foreach ($x in @(Get-ArmOrder @($g.Group | Sort-Object NoRank, Batch, Rank, { $_.Row.key }, Idx))) { $qq.Enqueue($x) }
            $perLane[$g.Name] = $qq
        }
        $sent = Get-SentToday $WorkspaceDir
        $sentFu = Get-SentFollowUpsToday $WorkspaceDir
        $sendDays = Get-SendDays $WorkspaceDir   # each planned day's places are added, so later days' caps see them
        for ($i = 0; $i -lt 366 -and ($fups.Count -or @($perLane.Values | Where-Object Count).Count); $i++) {
            $day = $today.AddDays($i); $k = $day.ToString('yyyy-MM-dd'); $win = Get-Window $day $Now
            $free = (Get-DailyCap $day $WorkspaceDir $sendDays) - [int]$pinW[$k]; $fuFree = $script:FollowUpCap - [int]$pinFu[$k]
            if ($i -eq 0) { $free -= $sent; $fuFree -= $sentFu; if ($win[0] -ge $win[1]) { $free = 0 } }
            $waFree = $(if ($i -eq 0) { Get-WhatsAppRoom $WorkspaceDir $day } else { Get-WhatsAppLimit $ramp $day }) - [int]$pinWa[$k]
            $fits = { param($x) $x.W -le $free -and (-not $x.Wa -or $x.W -le $waFree) }
            $placed = [Collections.Generic.List[object]]::new()
            foreach ($f in @($fups)) {
                if ($f.Natural.Date -gt $day -or -not (& $fits $f) -or $f.W -gt $fuFree) { continue }
                $placed.Add($f); $fups.Remove($f) | Out-Null; $free -= $f.W; $fuFree -= $f.W; if ($f.Wa) { $waFree -= $f.W }
            }
            $active = [Collections.Generic.List[string]]::new(); foreach ($n in $perLane.Keys) { if ($perLane[$n].Count) { $active.Add($n) } }
            $turn = if ($active.Count) { $i % $active.Count } else { 0 }
            while ($free -gt 0 -and $active.Count) {
                $drop = @()
                for ($j = 0; $j -lt $active.Count -and $free -gt 0; $j++) {
                    $n = $active[($turn + $j) % $active.Count]; $qq = $perLane[$n]
                    if (-not $qq.Count -or -not (& $fits $qq.Peek())) { $drop += $n; continue }
                    $x = $qq.Dequeue(); $placed.Add($x); $free -= $x.W; if ($x.Wa) { $waFree -= $x.W }
                    if (-not $qq.Count) { $drop += $n }
                }
                foreach ($n in $drop) { $active.Remove($n) | Out-Null }
                $turn = 0
            }
            # A place the next in line cannot take (a two-message WhatsApp, one past the warm-up) goes to the first later item that fits.
            foreach ($n in @($perLane.Keys)) {
                while ($free -gt 0 -and ($x = $perLane[$n] | Where-Object { & $fits $_ } | Select-Object -First 1)) {
                    $placed.Add($x); $free -= $x.W; if ($x.Wa) { $waFree -= $x.W }
                    $perLane[$n] = [Collections.Generic.Queue[object]]::new([object[]]@($perLane[$n] | Where-Object { -not [object]::ReferenceEquals($_, $x) }))
                }
            }
            $sendDays[$k] = [int]$sendDays[$k] + [int]$pinW[$k] + [int]($placed | Measure-Object W -Sum).Sum
            # Times: a logged follow-up already due keeps now, or its own time on its day; a now lane sends today at once; a row planned
            # before (its due is not the provisional start-of-day) keeps its due while that still falls on its day; the rest are random, in priority order.
            $random = [Collections.Generic.List[object]]::new()
            foreach ($x in $placed) {
                $was = [datetime]::MinValue
                $planned = [datetime]::TryParse("$($x.Row.due)", [ref]$was) -and $was -ne $day.AddHours($script:StartHour) -and $was.Date -eq $day -and $was -lt $win[1] -and ($i -eq 0 -or $was -ge $win[0])
                if ($x.Logged -and $i -eq 0 -and $x.Natural -le $win[0]) { $x.Row.due = $win[0].ToString('s') }
                elseif ($x.Logged -and $x.Natural.Date -eq $day -and $x.Natural -ge $win[0] -and $x.Natural -lt $win[1]) { $x.Row.due = $x.Natural.ToString('s') }
                elseif ($x.AtOnce -and $i -eq 0) { $x.Row.due = $win[0].ToString('s') }
                elseif (-not $planned) { $random.Add($x) }
            }
            $random = @(Get-ArmOrder $random)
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
        [scriptblock]$EmailCaller, [scriptblock]$WhatsAppCaller, [scriptblock]$VerifyCaller, [scriptblock]$ImapCaller, [scriptblock]$SessionCaller
    )
    $real = -not $VerifyCaller -and -not $WhatsAppCaller -and -not $EmailCaller -and -not $ImapCaller
    if ($real -and -not $SessionCaller) { $SessionCaller = { (Invoke-WahaGet "/api/sessions/$(Get-SendSetting WAHA_SESSION)").status } }
    if ($real) { $VerifyCaller = { param($path, $query) Invoke-WahaGet $path $query } }
    Import-Module (Join-Path $PSScriptRoot 'MorningReport.psm1')   # here, not at load: it imports this module
    if (Test-Path -LiteralPath (Join-Path $WorkspaceDir 'send-stop')) { return 'stopped: send-stop file is present' }
    Set-LastRun -WorkspaceDir $WorkspaceDir -Now $Now
    if ($SessionCaller) { Update-WhatsAppState $WorkspaceDir $SessionCaller }
    if ($VerifyCaller) { Resolve-SentUnknowns $WorkspaceDir $VerifyCaller }
    if ($real -or $ImapCaller) { Resolve-DeadEmails $WorkspaceDir $ImapCaller }
    # Re-plan before the day's first send, and whenever today has fewer rows that can go than the cap allows while later days hold some.
    $marker = Join-Path $WorkspaceDir 'send-plan.day'; $today = $Now.ToString('yyyy-MM-dd')
    $new = -not (Test-Path -LiteralPath $marker) -or (Get-Content -LiteralPath $marker -Raw).Trim() -ne $today
    $short = if (-not $new -and (Test-SendWindowOpen $Now)) { $f = Get-SendForecast -WorkspaceDir $WorkspaceDir -Now $Now; $f.Projected -lt $f.Cap -and $f.Later }
    if ($new) { Clear-Refusals $WorkspaceDir }   # each refused row gets a fresh try a day
    if ($new -or $short) {
        Update-SendPlan -WorkspaceDir $WorkspaceDir -Now $Now
        Set-Content -LiteralPath $marker -Value $today
    }
    # Per channel, from any lane: one send a run (every 10 minutes) so sends go out spread apart, more (up to MaxPerRun) when the runs
    # left today are too few for the rows still to go; now lanes send all due.
    $script:SentThisRun = @{}
    $toGo = (Get-SendForecast -WorkspaceDir $WorkspaceDir -Now $Now).ReadyRows
    $script:Quota = @{}; foreach ($ch in 'email', 'whatsapp') { $script:Quota[$ch] = Get-RunQuota ([int]$toGo[$ch]) $Now }
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        Invoke-LaneDue $WorkspaceDir $lane $Now $EmailCaller $WhatsAppCaller
    }
}

function Resolve-SentUnknowns([string]$WorkspaceDir, [scriptblock]$Caller) {
    # An unknown WhatsApp stops the channel, so the gateway's chat history settles it: listed is sent; not there 15 minutes on is
    # failed, and retried as a timeout.
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($o in @(Get-OpenSends $lane.FullName whatsapp)) {
            $since = Get-AttemptStart $lane.FullName whatsapp $o.Key $o.File
            if (-not $since) { continue }
            $seen = Test-WahaSentMessage $o.File $since.AddSeconds(-60) $Caller -After (Get-AttemptStart $lane.FullName whatsapp $o.Key $o.File -Latest)
            if (-not $seen -or ($seen -eq 'missing' -and ((Get-SgNow) - [datetime]$o.Time).TotalMinutes -lt 15)) { continue }
            $result, $why = if ($seen -eq 'sent') { 'sent', 'found in the gateway chat history' } else { 'failed', 'timed out: not in the gateway chat history' }
            Complete-Send -LaneDir $lane.FullName -Channel whatsapp -Key $o.Key -Result $result -File $o.File -Message $why
            if ($result -eq 'failed') {
                $at = Get-RetryAt $lane.FullName whatsapp $o.Key $o.File $why
                if (-not $at) { $at = (Get-SgNow).Date.AddDays(1).AddHours($script:StartHour) }   # no retry left today: tomorrow, never lost
                $part = Get-SendPart whatsapp $o.File; $done = @{}
                Read-SendQueue $lane.FullName | Where-Object { $_.key -eq $o.Key -and $_.channel -eq 'whatsapp' -and $part -in @(Get-RowFiles $lane.FullName $_ | ForEach-Object { Get-SendPart whatsapp $_ }) } |
                    ForEach-Object { $done[(Get-RowId $lane.FullName $_)] = $at }
                Complete-QueueRows $WorkspaceDir $lane.FullName $done
            }
            "resolved as $result`: $($o.Key) whatsapp"
        }
    }
}

function Resolve-DeadEmails([string]$WorkspaceDir, [scriptblock]$Caller) {
    # An email left 'attempting' by a run that died stops the channel. The Sent folder settles it once it is old enough to be open: there is
    # sent; not there is failed and kept for tomorrow. An 'unknown' (a timeout the mail server may have accepted) is never settled here.
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($o in @(Get-OpenSends $lane.FullName email)) {
            if ((Get-LastSend $lane.FullName email $o.Key $o.File).result -ne 'attempting') { continue }
            $since = Get-AttemptStart $lane.FullName email $o.Key $o.File -Latest
            $seen = if ($since) { Test-EmailSentCopy $o.File $since.AddMinutes(-1) $Caller }
            if (-not $seen) { continue }
            $result, $why = if ($seen -eq 'sent') { 'sent', 'found in the mailbox Sent folder' } else { 'failed', 'the run died mid-send: not in the mailbox Sent folder' }
            Complete-Send -LaneDir $lane.FullName -Channel email -Key $o.Key -Result $result -File $o.File -Message $why
            if ($result -eq 'failed') {
                $at = (Get-SgNow).Date.AddDays(1).AddHours($script:StartHour); $done = @{}
                Read-SendQueue $lane.FullName | Where-Object { $_.key -eq $o.Key -and $_.channel -eq 'email' -and [IO.Path]::GetFullPath((Get-RowFile $lane.FullName $_)) -eq [IO.Path]::GetFullPath($o.File) } |
                    ForEach-Object { $done[(Get-RowId $lane.FullName $_)] = $at }
                Complete-QueueRows $WorkspaceDir $lane.FullName $done
            }
            "resolved as $result`: $($o.Key) email"
        }
    }
}

function Clear-Refusals([string]$WorkspaceDir) {
    Invoke-WithQueueLock $WorkspaceDir {
        foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
            $rows = @(Read-SendQueue $lane.FullName)
            if (-not @($rows | Where-Object { $_.note -and $_.note -ne 'pinned' }).Count) { continue }
            foreach ($r in $rows) { if ($r.note -ne 'pinned') { $r.note = '' } }
            Write-SendQueue $lane.FullName $rows
        }
    }
}

function Get-RunsLeft([datetime]$Now) { [int][Math]::Max(1, [Math]::Ceiling(($Now.Date.AddHours($script:EndHour) - $Now).TotalMinutes / $script:RunMinutes)) }

function Get-RunQuota([int]$ToGo, [datetime]$Now) {
    [int][Math]::Min($script:MaxPerRun, [Math]::Max(1, [Math]::Ceiling($ToGo / (Get-RunsLeft $Now))))
}

function Invoke-LaneDue($WorkspaceDir, $lane, [datetime]$Now, $EmailCaller, $WhatsAppCaller) {
    # One lane's due sends. The queue lock covers only deciding what may go and writing the queue back; the network sends run
    # outside it (send.lock and the send log still stop a double send), so an owner move never waits on a send. Returns one line per item handled.
    # Rows go by due time, a row refused before after the rest; a refusal sends nothing, so the next row takes its turn.
    $plan = Invoke-WithQueueLock $WorkspaceDir {
        $queue = @(Read-SendQueue $lane.FullName)
        if (-not $queue.Count) { return }
        $atOnce = (Get-SendSchedule $lane.FullName) -eq 'now'
        $armOf = Get-HookArms $lane.FullName; $stopped = Get-StoppedChannels $lane.FullName
        $keep = @(); $lines = @(); $open = @(); $quota = @{}
        foreach ($q in $queue) {
            if (Test-InLog $lane.FullName $q) {
                # Already went: drop it, but keep an email or WhatsApp still unknown or being sent, which may yet be failed.
                if ($q.channel -in 'email', 'whatsapp' -and @(Get-RowFiles $lane.FullName $q | Where-Object { (Get-LastSend $lane.FullName $q.channel $q.key $_).result -ne 'sent' }).Count) { $keep += $q }
                continue
            }
            $keep += $q
            if ($q.channel -eq 'portal') { continue }   # needs Chrome: the portal runner sends it (Get-DuePortalItems)
            $why = Get-RowHold $lane.FullName $q $armOf $stopped
            if ($why -and $why -notlike 'refused:*') { if ($why -notin 'hook paused', 'unresolved send', 'whatsapp offline') { $lines += "held: $($why -replace ':.*'): $($q.key) $($q.channel)" }; continue }
            $firstFile = Get-FirstFile $q.file
            if ($firstFile) {
                # Email 2 (WhatsApp 2) is due follow_up_days after Email 1's (WhatsApp 1's) send; until that has gone it is not due.
                $first = Get-FirstSend $lane.FullName $q $firstFile; $days = Get-FollowUpDays $lane.FullName
                if ($first.result -ne 'sent' -or $null -eq $days) { continue }
                $at = ([datetime]$first.time).AddDays($days)
                if ($at -gt [datetime]$q.due) { $q.due = $at.ToString('s') }
            }
            if (([datetime]$q.due).Date -gt $Now.Date) { continue }
            $open += $q
        }
        $ready = @($open | Sort-Object { [bool]($_.note -and $_.note -ne 'pinned') }, { [datetime]$_.due })
        foreach ($ch in 'email', 'whatsapp') { $quota[$ch] = if ($atOnce) { [int]::MaxValue } else { $script:Quota[$ch] } }
        $send = @(); $cap = Get-DailyCap $Now $WorkspaceDir   # today's cap rests on earlier days only
        foreach ($q in $ready) {
            $future = [datetime]$q.due -gt $Now
            # Early only to catch up, and never a retry or moved item (pinned), a follow-up, a now lane or before the window.
            if ($future -and ($atOnce -or $quota[$q.channel] -le 1 -or $q.note -eq 'pinned' -or (Get-FirstFile $q.file) -or $Now.Hour -lt $script:StartHour -or $Now.Hour -ge $script:EndHour)) { continue }
            if (-not $future -and ($Now.Hour -ge $script:EndHour -or (Get-SentToday $WorkspaceDir) + (Get-RowWeight $lane.FullName $q) -gt $cap)) {
                $w = Get-Window $Now.Date.AddDays(1) $Now
                $q.due = (Get-RandomTimes 1 $w[0] $w[1])[0].ToString('s'); $lines += "moved to tomorrow: $($q.key) $($q.channel)"; continue
            }
            $send += $q
        }
        Write-SendQueue $lane.FullName $keep
        @{ Lines = $lines; Send = $send; Quota = $quota; AtOnce = $atOnce; Cap = $cap }
    }
    if (-not $plan) { return }
    $plan.Lines
    $done = @{}; $halted = @{}
    foreach ($q in $plan.Send) {
        if ($halted[$q.channel]) { continue }
        if (-not $plan.AtOnce -and [int]$script:SentThisRun[$q.channel] -ge $plan.Quota[$q.channel]) { continue }
        if ((Get-SentToday $WorkspaceDir) + (Get-RowWeight $lane.FullName $q) -gt $plan.Cap) { continue }
        if ($q.channel -eq 'whatsapp' -and (Get-RowWeight $lane.FullName $q) -gt (Get-WhatsAppRoom $WorkspaceDir $Now)) { continue }   # waits, unrefused, for the warm-up
        $file = Join-Path $lane.FullName "prospects/$($q.folder)/$($q.file)"
        try {
            if (-not (Test-Approved $lane.FullName $q (Get-LatestApprovals $lane.FullName))) { throw "Not approved in approvals.csv as it now stands: $($q.folder)/$($q.file)" }
            $p = @{ LaneDir = $lane.FullName; Key = $q.key; Folder = $q.folder; File = $file }
            $r = if ($q.channel -eq 'email') {
                if ($EmailCaller) { $p.Caller = $EmailCaller }; Send-OutreachEmail @p
            } else {
                if ($WhatsAppCaller) { $p.Caller = $WhatsAppCaller }; Send-OutreachWhatsApp @p
            }
            if (-not $plan.AtOnce) { $script:SentThisRun[$q.channel]++ }
            # An unknown WhatsApp stays queued until it is resolved.
            if (-not ($r -eq 'unknown' -and $q.channel -eq 'whatsapp')) { $done[(Get-RowId $lane.FullName $q)] = $null }
            if ($r -eq 'failed') {
                $id = Get-RowId $lane.FullName $q
                $l = Read-SendLog $lane.FullName $q.channel | Where-Object key -EQ $q.key | Select-Object -Last 1
                $fault = Get-SendFault $l.error
                if ($fault -eq 'session') {
                    # The gateway lost its session: nothing about this item, so it keeps its place and the channel waits.
                    Set-Content -LiteralPath (Get-OfflinePath $WorkspaceDir) -Value 'send refused: session'
                    $done.Remove($id); $halted[$q.channel] = $true
                } else {
                    $at = Get-RetryAt $lane.FullName $q.channel $q.key $l.file $l.error -Now ([datetime]$l.time)   # both deciders use the failure's own time
                    # A failed send stays queued unless the recipient itself was refused: tomorrow, or in a week once it has failed on three days.
                    if (-not $at -and $fault -ne 'recipient') {
                        $part = Get-SendPart $q.channel $l.file
                        $failedDays = @(Read-SendLog $lane.FullName $q.channel | Where-Object { $_.key -eq $q.key -and $_.result -eq 'failed' -and (Get-SendPart $q.channel $_.file) -eq $part } | ForEach-Object { "$($_.time)".Substring(0, 10) } | Select-Object -Unique).Count
                        $at = (Get-SgNow).Date.AddDays($(if ($failedDays -ge 3) { 7 } else { 1 })).AddHours($script:StartHour)
                    }
                    if ($at) { $done[$id] = $at }
                }
            }
            "$r`: $($q.key) $($q.channel)"
        } catch {
            # A refusal of the whole channel (a limit, a stop, a held lock) is not this row's fault: no note, no more tries this run.
            if ($_.Exception.Message -match 'cap of|sending is stopped|stopped until|reply_owner|send\.lock') { $halted[$q.channel] = $true }
            else { $done[(Get-RowId $lane.FullName $q)] = $_.Exception.Message }
            "not sent: $($q.key) $($q.channel): $($_.Exception.Message)"
        }
    }
    Complete-QueueRows $WorkspaceDir $lane.FullName $done
}

function Complete-QueueRows([string]$WorkspaceDir, [string]$LaneDir, [hashtable]$Done) {
    # Write back under the lock from a fresh read, so a row added or moved meanwhile survives. By row id: $null drops it, a time
    # moves and pins it, a text notes it.
    if (-not $Done.Count) { return }
    Invoke-WithQueueLock $WorkspaceDir {
        $rows = foreach ($row in @(Read-SendQueue $LaneDir)) {
            $id = Get-RowId $LaneDir $row
            if (-not $Done.ContainsKey($id)) { $row; continue }
            if ($Done[$id] -is [datetime]) { $row.due = $Done[$id].ToString('s'); $row.note = 'pinned'; $row }
            elseif ($null -ne $Done[$id]) { $row.note = $Done[$id]; $row }
        }
        Write-SendQueue $LaneDir @($rows)
    }
}

Export-ModuleMember -Function Test-WhatsAppOffline, Get-HookPause, Get-LatestApprovals, Get-UnapprovedItems, Test-InLog, Read-SendQueue, Add-ToSendQueue, Invoke-DueSends, Update-SendPlan, Move-SendItem, Switch-SendItems, Get-DuePortalItems, Get-RowWeight, Get-SendForecast, Get-DayTotal, Test-SendWindowOpen, Get-RefusedItems
