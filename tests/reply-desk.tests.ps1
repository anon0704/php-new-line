# Tests for scripts/reply-desk/ReplyDesk.psm1 capture and record, with a mocked gateway. Invented prospects; nothing real is read or sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyDesk.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force -DisableNameChecking

$regCols = 'key', 'uen', 'name', 'status', 'reasons', 'first_seen', 'last_seen', 'phone', 'website', 'grade', 'sources', 'other_lanes', 'rank_reason', 'skipped', 'digital', 'agency', 'staff', 'hook_arm'
$sendCols = 'time', 'key', 'folder', 'account', 'recipient', 'file', 'hash', 'result', 'error'

function New-ReplyLane([string]$Ws, [string]$Name, [hashtable[]]$Prospects) {
    # Prospects: @{ key; name; number; status; sent }
    $lane = Join-Path $Ws "lanes/$Name"; New-Item -ItemType Directory $lane -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Letitia`nnotify_to: 120363000000000001@g.us" -Encoding utf8
    $reg = foreach ($p in $Prospects) { $o = [ordered]@{}; foreach ($c in $regCols) { $o[$c] = '' }; $o.key = $p.key; $o.name = $p.name; $o.status = $p.status; [pscustomobject]$o }
    $reg | Export-Csv "$lane/prospects.csv" -NoTypeInformation -Encoding utf8
    foreach ($p in $Prospects) {
        $o = [ordered]@{}; foreach ($c in $sendCols) { $o[$c] = '' }
        $o.time = $p.sent; $o.key = $p.key; $o.folder = "folder-$($p.key)"; $o.account = 'test'; $o.recipient = "+65 $($p.number)"; $o.file = "x/outbox/whatsapp.txt"; $o.result = 'sent'
        [pscustomobject]$o | Export-Csv "$lane/sends-whatsapp.csv" -Append -NoTypeInformation
    }
    $lane
}

function New-Gateway($Chats, $Lids, $Messages) {
    # A mocked caller that records every path it is asked for.
    $global:calls = @()
    { param($path, $query)
        $global:calls += $path
        if ($path -match '/lids$') { return @($Lids) }
        if ($path -match '/chats$') { return @($Chats) }
        if ($path -match '/chats/([^/]+)/messages$') {
            $id = [uri]::UnescapeDataString($Matches[1])
            if ($Messages.ContainsKey($id)) {
                $all = @($Messages[$id]); $limit = [int]$query.limit; $off = [int]$query.offset
                return @($all | Select-Object -Skip $off -First $limit)
            }
            return @()
        }
        throw "unexpected path $path"
    }.GetNewClosure()
}

function msg([string]$Id, [bool]$FromMe, [string]$Body, [long]$Ts) { [pscustomobject]@{ id = $Id; fromMe = $FromMe; body = $Body; timestamp = $Ts; hasMedia = $false } }
$sendAt = '2026-11-10T10:00:00'        # Singapore time; 02:00 UTC
$sendEpoch = [long]([datetimeoffset]::new([datetime]'2026-11-10T02:00:00', [timespan]::Zero)).ToUnixTimeSeconds()
$now = [datetime]'2026-11-13T12:00:00'

$ws = New-TestLane
$lane = New-ReplyLane $ws 'a' @(
    @{ key = 'K1'; name = 'Alpha Pte'; number = '91110001'; status = 'sent'; sent = $sendAt }
    @{ key = 'K2'; name = 'Beta Pte'; number = '91110002'; status = 'sent'; sent = $sendAt }
    @{ key = 'K3'; name = 'Gamma Pte'; number = '91110003'; status = 'meeting-booked'; sent = $sendAt }
    @{ key = 'K4'; name = 'Delta Pte'; number = '91110004'; status = 'sent'; sent = $sendAt }
)
$chats = @(
    [pscustomobject]@{ id = '6591110001@c.us'; conversationTimestamp = $sendEpoch + 5000 }
    [pscustomobject]@{ id = '6591110002@c.us'; conversationTimestamp = $sendEpoch + 100 }
    [pscustomobject]@{ id = '111222@lid'; conversationTimestamp = $sendEpoch + 6000 }
    [pscustomobject]@{ id = '6591110003@c.us'; conversationTimestamp = $sendEpoch + 7000 }
    [pscustomobject]@{ id = '6591110004@c.us'; conversationTimestamp = $sendEpoch + 8000 }
)
$lids = @([pscustomobject]@{ lid = '111222@lid'; pn = '6591110002@c.us' })
$messages = @{
    '6591110001@c.us' = @(
        msg 'o1' $true 'our opener' ($sendEpoch + 10)
        msg 'a1' $false 'Thank you for contacting Alpha! Our operating hours is from Mon to Friday.' ($sendEpoch + 600)
        msg 'h1' $false 'No thanks' ($sendEpoch + 5000)
        msg 'old' $false 'a message from before our send' ($sendEpoch - 99999)
    )
    '111222@lid' = @(msg 'h2' $false 'What is this about?' ($sendEpoch + 6000))
    '6591110003@c.us' = @(msg 'h3' $false 'Yes please send details' ($sendEpoch + 7000))
    '6591110004@c.us' = @(msg 's1' $false 'please remove me' ($sendEpoch + 8000))
}

$gw = New-Gateway $chats $lids $messages
$r = Invoke-ReplyCapture -WorkspaceDir $ws -Caller $gw -Session 'test' -Now $now
$rows = @(Import-Csv "$lane/replies.csv")
Assert-Equal 5 $rows.Count 'five replies are recorded: one auto, three human, one stop (the older message is ignored)'
Assert-Equal 'auto' (($rows | Where-Object msg_id -EQ 'a1').class) 'the away message is recorded as auto'
Assert-Equal 'refusal' (($rows | Where-Object msg_id -EQ 'h1').class) 'No thanks is a refusal'
Assert-Equal 'K2' (($rows | Where-Object msg_id -EQ 'h2').key) 'a reply under the linked id is matched to its prospect'
Assert-True (-not ($rows | Where-Object msg_id -EQ 'old')) 'a message from before our first send is ignored'
$reg = @(Import-Csv "$lane/prospects.csv")
Assert-Equal 'replied' (($reg | Where-Object key -EQ 'K1').status) 'a human reply moves sent to replied'
Assert-Equal 'replied' (($reg | Where-Object key -EQ 'K2').status) 'a linked-id reply moves its prospect too'
Assert-Equal 'meeting-booked' (($reg | Where-Object key -EQ 'K3').status) 'a prospect already past sent keeps its status'
Assert-Equal 'replied' (($reg | Where-Object key -EQ 'K4').status) 'a stop reply is a human reply and moves the prospect'
$plog = @(Import-Csv "$lane/prospect-log.csv" | Where-Object { $_.to -eq 'replied' })
Assert-True (-not ($plog | Where-Object { $_.positive })) 'the move writes no positive flag'
$dnc = @(Import-Csv "$lane/do-not-contact.csv")
Assert-Equal 1 $dnc.Count 'a stop request writes do-not-contact.csv'
Assert-True ($dnc[0].number -eq '6591110004') 'with the prospect number'
Assert-True ($r.New -eq 5) 'the run reports five new replies'

# Reading the same chats again records nothing new.
$gw2 = New-Gateway $chats $lids $messages
Invoke-ReplyCapture -WorkspaceDir $ws -Caller $gw2 -Session 'test' -Now $now.AddMinutes(5) | Out-Null
Assert-Equal 5 @(Import-Csv "$lane/replies.csv").Count 'a second run records no duplicate'
Assert-Equal 1 @(Import-Csv "$lane/do-not-contact.csv").Count 'and no second do-not-contact row'

# Incremental: an unchanged chat is not read after the first run, except in the daily sweep.
$gw3 = New-Gateway $chats $lids $messages
Invoke-ReplyCapture -WorkspaceDir $ws -Caller $gw3 -Session 'test' -Now $now.AddMinutes(10) | Out-Null
Assert-Equal 0 @($global:calls | Where-Object { $_ -match '/messages$' }).Count 'no chat is read when none has newer activity'
$gw4 = New-Gateway $chats $lids $messages
Invoke-ReplyCapture -WorkspaceDir $ws -Caller $gw4 -Session 'test' -Now $now.AddDays(1) | Out-Null
Assert-True (@($global:calls | Where-Object { $_ -match '/messages$' }).Count -ge 4) 'the first run of a new day sweeps every messaged prospect'

# A new reply in a chat with newer activity is picked up.
$newTs = [long]([datetimeoffset]::new($now.AddDays(1).AddMinutes(2).AddHours(-8), [timespan]::Zero)).ToUnixTimeSeconds()
$chats5 = @($chats | ForEach-Object { $_ }); $chats5[1] = [pscustomobject]@{ id = '6591110002@c.us'; conversationTimestamp = $newTs }
$messages['6591110002@c.us'] = @(msg 'h4' $false 'Interested, call me' $newTs)
$gw5 = New-Gateway $chats5 $lids $messages
$r5 = Invoke-ReplyCapture -WorkspaceDir $ws -Caller $gw5 -Session 'test' -Now $now.AddDays(1).AddMinutes(5)
Assert-Equal 1 $r5.New 'a new reply is recorded'
Assert-Equal 'interest' (@(Import-Csv "$lane/replies.csv") | Where-Object msg_id -EQ 'h4' | ForEach-Object class) 'and classed'

# More than one page of messages is paged until a recorded id is reached.
$ws2 = New-TestLane
$lane2 = New-ReplyLane $ws2 'b' @(@{ key = 'P1'; name = 'Page Pte'; number = '91110009'; status = 'sent'; sent = $sendAt })
$many = @(1..230 | ForEach-Object { msg "m$_" $false "message $_" ($sendEpoch + 100 + $_) })
$gwp = New-Gateway @([pscustomobject]@{ id = '6591110009@c.us'; conversationTimestamp = $sendEpoch + 400 }) @() @{ '6591110009@c.us' = $many }
Invoke-ReplyCapture -WorkspaceDir $ws2 -Caller $gwp -Session 'test' -Now $now | Out-Null
Assert-Equal 230 @(Import-Csv "$lane2/replies.csv").Count 'a chat with more than one page of messages is read in full'

# A gateway failure on one chat skips it and the rest are still read.
$ws3 = New-TestLane
$lane3 = New-ReplyLane $ws3 'c' @(
    @{ key = 'F1'; name = 'Fail Pte'; number = '91110011'; status = 'sent'; sent = $sendAt }
    @{ key = 'F2'; name = 'Fine Pte'; number = '91110012'; status = 'sent'; sent = $sendAt }
)
$bad = { param($path, $query)
    if ($path -match '/lids$') { return @() }
    if ($path -match '/chats$') { return @([pscustomobject]@{ id = '6591110011@c.us'; conversationTimestamp = 9999999999 }, [pscustomobject]@{ id = '6591110012@c.us'; conversationTimestamp = 9999999999 }) }
    if ($path -match '6591110011') { throw 'timed out' }
    return @([pscustomobject]@{ id = 'z1'; fromMe = $false; body = 'No thanks'; timestamp = 1794288018; hasMedia = $false })
}
Invoke-ReplyCapture -WorkspaceDir $ws3 -Caller $bad -Session 'test' -Now $now | Out-Null
Assert-Equal 1 @(Import-Csv "$lane3/replies.csv").Count 'one chat failing does not stop the others'
$recovered = { param($path, $query)
    if ($path -match '/lids$') { return @() }
    if ($path -match '/chats$') { return @([pscustomobject]@{ id = '6591110011@c.us'; conversationTimestamp = 1 }, [pscustomobject]@{ id = '6591110012@c.us'; conversationTimestamp = 1 }) }
    if ($path -match '6591110011') { return @([pscustomobject]@{ id = 'z0'; fromMe = $false; body = 'Not interested'; timestamp = 1794288030; hasMedia = $false }) }
    return @([pscustomobject]@{ id = 'z1'; fromMe = $false; body = 'No thanks'; timestamp = 1794288018; hasMedia = $false })
}
Invoke-ReplyCapture -WorkspaceDir $ws3 -Caller $recovered -Session 'test' -Now $now.AddMinutes(5) | Out-Null
Assert-Equal 2 @(Import-Csv "$lane3/replies.csv").Count 'a chat whose read failed is read again on the next run, though its activity is older than the last run'

# A lane without reply_owner is skipped.
$ws4 = New-TestLane
$lane4 = New-ReplyLane $ws4 'd' @(@{ key = 'N1'; name = 'No Owner'; number = '91110013'; status = 'sent'; sent = $sendAt })
Set-Content "$lane4/lane.md" 'other: x' -Encoding utf8
$gwn = New-Gateway @([pscustomobject]@{ id = '6591110013@c.us'; conversationTimestamp = 9999999999 }) @() @{ '6591110013@c.us' = @(msg 'n1' $false 'No thanks' 1794288018) }
Invoke-ReplyCapture -WorkspaceDir $ws4 -Caller $gwn -Session 'test' -Now $now | Out-Null
Assert-True (-not (Test-Path "$lane4/replies.csv")) 'a lane with no reply_owner is skipped'

# A busy lane lock records the reply and syncs the status on the next run.
$ws5 = New-TestLane
$lane5 = New-ReplyLane $ws5 'e' @(@{ key = 'L1'; name = 'Lock Pte'; number = '91110014'; status = 'sent'; sent = $sendAt })
$gwl = New-Gateway @([pscustomobject]@{ id = '6591110014@c.us'; conversationTimestamp = $sendEpoch + 500 }) @() @{ '6591110014@c.us' = @(msg 'l1' $false 'No thanks' ($sendEpoch + 500)) }
$lock = [IO.File]::Open("$lane5/prospect-engine.lock", 'OpenOrCreate', 'ReadWrite', 'None')
try { Invoke-ReplyCapture -WorkspaceDir $ws5 -Caller $gwl -Session 'test' -Now $now | Out-Null } finally { $lock.Dispose() }
Assert-Equal 1 @(Import-Csv "$lane5/replies.csv").Count 'a busy lane lock still records the reply'
Assert-Equal 'sent' (@(Import-Csv "$lane5/prospects.csv") | ForEach-Object status) 'and leaves the status for the next run'
Invoke-ReplyCapture -WorkspaceDir $ws5 -Caller $gwl -Session 'test' -Now $now.AddMinutes(5) | Out-Null
Assert-Equal 'replied' (@(Import-Csv "$lane5/prospects.csv") | ForEach-Object status) 'the next run syncs the status'

# A linked-id chat the gateway does not list is still read on an incremental run, and a persistent read error does not hold the desk in full mode.
$wsx = New-TestLane
$lanex = New-ReplyLane $wsx 'k' @(@{ key = 'V1'; name = 'Unlisted Pte'; number = '91110071'; status = 'sent'; sent = $sendAt })
$tsx = [long]([datetimeoffset]::new($now.AddHours(-8), [timespan]::Zero)).ToUnixTimeSeconds()
$gwx = New-Gateway @([pscustomobject]@{ id = '6591110071@c.us'; conversationTimestamp = 1 }) @([pscustomobject]@{ lid = '777@lid'; pn = '6591110071@c.us' }) @{ '777@lid' = @(msg 'v1' $false 'No thanks' ($tsx - 20)) }
Invoke-ReplyCapture -WorkspaceDir $wsx -Caller (New-Gateway @() @() @{}) -Session 'test' -Now $now.AddMinutes(-70) | Out-Null
Invoke-ReplyCapture -WorkspaceDir $wsx -Caller $gwx -Session 'test' -Now $now | Out-Null
Assert-Equal 1 @(Import-Csv "$lanex/replies.csv").Count 'a reply under a linked id the chat list omits is found on the next run'

# A send logged without the country code is still read under the full number.
$wsb = New-TestLane
$laneb = New-ReplyLane $wsb 'm' @(@{ key = 'W1'; name = 'Bare Pte'; number = '91110081'; status = 'sent'; sent = $sendAt })
(Get-Content "$laneb/sends-whatsapp.csv") -replace '\+65 91110081', '91110081' | Set-Content "$laneb/sends-whatsapp.csv"
Invoke-ReplyCapture -WorkspaceDir $wsb -Caller (New-Gateway @() @() @{ '6591110081@c.us' = @(msg 'w1' $false 'please remove me' ($sendEpoch + 50)) }) -Session 'test' -Now $now | Out-Null
Assert-Equal '6591110081' (Import-Csv "$laneb/do-not-contact.csv" | ForEach-Object number) 'a stop from a number logged without 65 is read and blocked'

# The desk: launches, notices, incidents.
$ws6 = New-TestLane
$lane6 = New-ReplyLane $ws6 'f' @(
    @{ key = 'Q1'; name = 'Quill Pte'; number = '91110021'; status = 'sent'; sent = $sendAt }
    @{ key = 'Q2'; name = 'Quartz Pte'; number = '91110022'; status = 'sent'; sent = $sendAt }
    @{ key = 'Q3'; name = 'Quasar Pte'; number = '91110023'; status = 'sent'; sent = $sendAt }
)
$tsNow = [long]([datetimeoffset]::new($now.AddHours(-8), [timespan]::Zero)).ToUnixTimeSeconds()
$msgs6 = @{
    '6591110021@c.us' = @((msg 'q1a' $false 'Thank you for contacting Quill! We will get back to you shortly.' ($tsNow - 120)), (msg 'q1b' $false 'No thanks' ($tsNow - 60)))
    '6591110022@c.us' = @(msg 'q2a' $false 'Sorry how do you get my mobile no.?' ($sendEpoch + 86400 + 100))
    '6591110023@c.us' = @(msg 'q3a' $false 'please remove me' ($tsNow - 30))
}
$chats6 = @(foreach ($k in $msgs6.Keys) { [pscustomobject]@{ id = $k; conversationTimestamp = $tsNow } })
$global:posts = @(); $global:launched = @(); $global:telegram = @(); $global:finished = @(); $global:wa = 'WORKING'
$post = { param($path, $body) $global:posts += [pscustomobject]@{ path = $path; chat = $body.chatId; text = $body.text }; [pscustomobject]@{ id = "p$($global:posts.Count)" } }
function Step-Desk([string]$Ws, [datetime]$At, $PostCaller = $post) {
    Invoke-ReplyDesk -WorkspaceDir $Ws -ReadCaller (New-Gateway $chats6 @() $msgs6) -PostCaller $PostCaller -Session 'test' -Now $At -SessionCaller { $global:wa } -Pinger { param($t) $global:telegram += $t } -Finisher { param($l, $n) $global:finished += "$l $n" } -HostCaller { throw 'no visit here' } -Launcher { param($k, $c) $global:launched += "$k $c".Trim() } 3>$null
}
function Set-Draft($Lane, [string]$Id, [string]$Key, [string]$Status, [datetime]$At, [string]$Action = 'SEND') { Add-ReplyDraft $Lane @([pscustomobject]@{ key = $Key; msg_id = $Id }) $Action $Status 'Thank you, our door is open.' $At.ToString('s') }
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyDrafts.psm1') -Force
$env:WAHA_SESSION = 'test'; $env:OWNER_MOBILE = '91110000'

Step-Desk $ws6 $now | Out-Null
Assert-Equal 'Reply 6591110022@c.us' ($global:launched -join ',') 'the oldest waiting reply is answered first, one run at a time'
Assert-Equal 0 $global:posts.Count 'nothing is posted before there is an answer'
$null = Set-Draft $lane6 'q2a' 'Q2' 'sent' $now.AddMinutes(4)
Step-Desk $ws6 $now.AddMinutes(5) | Out-Null
Assert-Equal 1 $global:posts.Count 'one notice for one answered reply'
Assert-True ($global:posts[0].chat -eq '120363000000000001@g.us' -and $global:posts[0].text -match '(?s)Quartz Pte.*They wrote.*how do you get my mobile.*We replied.*13 Nov 12:04.*our door is open') 'their words on top, ours below, with the time'
Assert-Equal 'Reply 6591110021@c.us' $global:launched[-1] 'and the next chat is started; the stop request never is'
$null = Set-Draft $lane6 'q1b' 'Q1' 'skipped' $now.AddMinutes(8) 'SKIP'
Step-Desk $ws6 $now.AddMinutes(9) | Out-Null
Assert-True ($global:posts.Count -eq 1 -and $global:launched.Count -eq 2) 'a skipped reply is not posted, nothing is posted twice, and nothing is left to start'

# A post that fails is retried; a send left part-way is finished.
$ws7 = New-TestLane; Copy-Item "$ws6/lanes" $ws7 -Recurse; $lane7 = "$ws7/lanes/f"; Remove-Item "$lane7/reply-drafts.csv"
$null = Set-Draft $lane7 'q2a' 'Q2' 'sent' $now
$null = Set-Draft $lane7 'q1b' 'Q1' 'unknown' $now
Step-Desk $ws7 $now.AddMinutes(1) { param($p, $b) throw 'gateway down' } | Out-Null
Assert-Equal 0 $global:finished.Count 'a send under 10 minutes old is left alone'
$global:posts = @(); Step-Desk $ws7 $now.AddMinutes(11) | Out-Null
Assert-Equal 1 $global:posts.Count 'a notice that failed goes on a later run'
Assert-Equal 'f 2' ($global:finished -join ',') 'a send left part-way is finished after 10 minutes'

# Unanswered for 5 minutes: the engine's fault starts one repair, and the owner hears only once they are answered.
$ws8 = New-TestLane; Copy-Item "$ws6/lanes" $ws8 -Recurse; $lane8 = "$ws8/lanes/f"; Remove-Item "$lane8/reply-drafts.csv"
$null = Set-Draft $lane8 'q1b' 'Q1' 'skipped' $now 'SKIP'
$global:posts = @(); $global:launched = @()
0..5 | ForEach-Object { Step-Desk $ws8 $now.AddMinutes($_) | Out-Null }
Assert-Equal 'Reply 6591110022@c.us,Reply 6591110022@c.us,Repair' ($global:launched -join ',') 'two quick tries, then a repair run'
Assert-Equal 0 $global:posts.Count 'the owner is not disturbed while it is being fixed'
$busy = [IO.File]::Open("$ws8/reply-run-reply.lock", 'OpenOrCreate', 'ReadWrite', 'None')
try { Step-Desk $ws8 $now.AddMinutes(17) | Out-Null } finally { $busy.Dispose() }
Assert-Equal 3 $global:launched.Count 'nothing starts while a run is working'
Step-Desk $ws8 $now.AddMinutes(18) | Out-Null
Assert-Equal 'Reply 6591110022@c.us' $global:launched[-1] 'it keeps trying every 15 minutes'
New-Item -ItemType Directory "$ws8/logs" -Force | Out-Null
Set-Content "$ws8/logs/reply-run-repair-99990101-000000.log" "Done.`nProblem: a script could not start.`nFix: the path was corrected.`nChecks: all green."
$null = Set-Draft $lane8 'q2a' 'Q2' 'sent' $now.AddMinutes(20)
Step-Desk $ws8 $now.AddMinutes(21) | Out-Null
$fixed = @($global:posts | Where-Object { $_.text -match '^\*Fixed' })
Assert-True ($fixed.Count -eq 1 -and $fixed[0].text -match '(?s)Quartz Pte.*path was corrected.*all green.*they have been replied to') 'then one message: the problem, the fix, the checks, and that they were answered'

# A repair that needs the owner says so at once; a stop request meanwhile ends the incident with no claim of an answer.
$ws12 = New-TestLane; Copy-Item "$ws6/lanes" $ws12 -Recurse; $lane12 = "$ws12/lanes/f"; Remove-Item "$lane12/reply-drafts.csv"
$null = Set-Draft $lane12 'q1b' 'Q1' 'held' $now
$global:posts = @(); $global:launched = @()
0..5 | ForEach-Object { Step-Desk $ws12 $now.AddMinutes($_) | Out-Null }
Assert-Equal '6591110000@c.us' (@($global:posts | Where-Object { $_.text -match 'Needs you.*Quill' }).chat -join ',') 'a held answer the owner was not told of is told once, on their own phone'
New-Item -ItemType Directory "$ws12/logs" -Force | Out-Null
Set-Content "$ws12/logs/reply-run-repair-20200101-000000.log" 'Needs you: an old step.'
Set-Content "$ws12/logs/reply-run-repair-99990101-000000.log" "Problem: the disk is full.`nNeeds you: free some space on drive C."
6..7 | ForEach-Object { Step-Desk $ws12 $now.AddMinutes($_) | Out-Null }
Assert-Equal 1 @($global:posts | Where-Object { $_.text -match 'What to do: free some space' }).Count 'the step the repair run found is told once, without waiting an hour'
Assert-Equal 0 @($global:posts | Where-Object { $_.text -match 'old step' }).Count 'never a step from an earlier repair'
[pscustomobject]@{ time = 'x'; key = 'Q2'; number = '6591110022'; msg_id = 'zz' } | Export-Csv "$lane12/do-not-contact.csv" -Append
$global:posts = @(); Step-Desk $ws12 $now.AddMinutes(8) | Out-Null
Assert-Equal 0 $global:posts.Count 'and one who asked to stop is not reported as answered'

# Only the owner can sign in: told at once with the step, no repair run.
$ws9 = New-TestLane; Copy-Item "$ws6/lanes" $ws9 -Recurse; $lane9 = "$ws9/lanes/f"; Remove-Item "$lane9/reply-drafts.csv"
New-Item -ItemType Directory "$ws9/logs" -Force | Out-Null
Set-Content "$ws9/logs/reply-run-reply-1.log" 'Failed to authenticate: OAuth session expired and could not be refreshed'
$global:posts = @(); $global:launched = @()
0..9 | ForEach-Object { Step-Desk $ws9 $now.AddMinutes($_) | Out-Null }
Assert-True ('Repair' -notin $global:launched -and @($global:posts | Where-Object { $_.text -match 'Replies are stuck' -and $_.text -match '/login' }).Count -eq 1) 'an expired login is told once, with what to do'
Assert-True ('Reply 6591110021@c.us' -in $global:launched) 'one stuck chat does not block the next'

# WhatsApp down: restarted, told on Telegram after 5 minutes, and nothing is drafted meanwhile.
$ws10 = New-TestLane; Copy-Item "$ws6/lanes" $ws10 -Recurse; Remove-Item "$ws10/lanes/f/reply-drafts.csv"
$global:posts = @(); $global:launched = @(); $global:wa = 'FAILED'
0..7 | ForEach-Object { Step-Desk $ws10 $now.AddMinutes($_) | Out-Null }
Assert-True ($global:launched.Count -eq 0 -and $global:posts[0].path -eq '/api/sessions/test/restart') 'a failed session is restarted and no run is wasted'
Assert-True ($global:telegram.Count -eq 1 -and $global:telegram[0] -match 'QR code' -and $global:telegram[0] -notmatch 'Quartz|Quill') 'and told once on Telegram, naming no prospect'
$global:wa = 'WORKING'; $global:posts = @(); Step-Desk $ws10 $now.AddMinutes(9) | Out-Null
Assert-True ($global:posts[0].text -match '^\*Fixed:\* WhatsApp' -and $global:launched.Count -eq 1) 'when it returns she is told and replies resume'

# An answer with no second opinion after 90 minutes gets a headless one.
$global:launched = @()
Step-Desk $ws6 $now.AddMinutes(60) | Out-Null
Assert-Equal 0 $global:launched.Count 'the in-app opinion has its turn first'
Step-Desk $ws6 $now.AddMinutes(100) | Out-Null; Step-Desk $ws6 $now.AddMinutes(101) | Out-Null
Assert-Equal 'Opinion' ($global:launched -join ',') 'then one headless run'

$a = Get-RunArgs Reply '1@c.us' @('W:\ws')
Assert-True ($a -match 'dontAsk' -and $a -notmatch 'dangerously|bypass' -and $a -match '--max-budget-usd' -and $a.Contains('--add-dir "W:\ws"') -and $a -match 'disallowedTools PowerShell' -and $a -notmatch 'Bash(?!\(pwsh -NoProfile -File \./scripts/reply-desk/)') 'a reply run may run only the named scripts'
Assert-True ($a -match 'Send-ReplyDraft' -and (Get-RunArgs Opinion '' @('W:\ws')) -notmatch 'Send-ReplyDraft') 'and an opinion run cannot send'

# A lane with no reply_owner is skipped entirely.
$ws11 = New-TestLane
$lane11 = New-ReplyLane $ws11 'i' @(@{ key = 'T1'; name = 'No Owner Pte'; number = '91110021'; status = 'sent'; sent = $sendAt })
Set-Content "$lane11/lane.md" 'other: x' -Encoding utf8
$global:posts = @(); $global:launched = @(); Step-Desk $ws11 $now | Out-Null
Assert-True (-not $global:posts -and -not $global:launched) 'a lane with no reply_owner does nothing'
# A reply within 20 seconds of our message is a machine, whatever it says.
$ws9 = New-TestLane
$lane9 = New-ReplyLane $ws9 'i' @(
    @{ key = 'I1'; name = 'Instant Pte'; number = '91110041'; status = 'sent'; sent = $sendAt }
    @{ key = 'I2'; name = 'Stopper Pte'; number = '91110042'; status = 'sent'; sent = $sendAt }
)
$m9 = @{
    '6591110041@c.us' = @(
        msg 'i4' $false 'ok sure' ($sendEpoch + 915)
        msg 'i3' $true 'our answer' ($sendEpoch + 900)
        msg 'i2' $false 'Hihi' ($sendEpoch + 48)
        msg 'i1' $false 'My name is Sam, looking forward to working with you' ($sendEpoch + 12)
        msg 'i0' $true 'our opener' ($sendEpoch + 10)
    )
    '6591110042@c.us' = @(msg 's0' $true 'our opener' ($sendEpoch + 10); msg 's2' $false 'stop' ($sendEpoch + 15))
}
$c9 = @($m9.Keys | ForEach-Object { [pscustomobject]@{ id = $_; conversationTimestamp = $sendEpoch + 915 } })
Invoke-ReplyCapture -WorkspaceDir $ws9 -Caller (New-Gateway $c9 @() $m9) -Session 'test' -Now $now | Out-Null
$r9 = @{}; Import-Csv "$lane9/replies.csv" | ForEach-Object { $r9[$_.msg_id] = $_.class }
Assert-Equal 'auto' $r9['i1'] 'an instant reply written like a person is auto'
Assert-Equal 'interest' $r9['i2'] 'a reply 38 seconds later is a person'
Assert-Equal 'interest' $r9['i4'] 'a quick answer after a person has written stays human'
Assert-Equal 'stop' $r9['s2'] 'an instant stop request is still honoured'
$m9['6591110041@c.us'] += (msg 'i5' $true 'our follow-up' ($sendEpoch + 1000)), (msg 'i6' $false 'thanks' ($sendEpoch + 1005))
Invoke-ReplyCapture -WorkspaceDir $ws9 -Caller (New-Gateway $c9 @() $m9) -Session 'test' -Now $now.AddDays(1) | Out-Null
Assert-Equal 'interest' (Import-Csv "$lane9/replies.csv" | Where-Object msg_id -EQ 'i6').class 'a person recorded in an earlier run keeps later quick answers human'

Complete-Test
