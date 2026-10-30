# Tests for scripts/outreach-send/SendQueue.psm1 with mocked callers. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendQueue.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$env:SENDER_EMAIL = 'sender@example.com'; $env:SENDER_NAME = 'Test Sender'; $env:WAHA_SESSION = 'test'

function New-QueueLane([string]$Ws, [string]$Name, [int]$Count) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path $lane -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    $items = foreach ($n in 1..$Count) {
        $f = "p$n"; New-Item -ItemType Directory -Path "$lane/prospects/$f" -Force | Out-Null
        Set-Content "$lane/prospects/$f/contacts.md" "- Email: p$n@example.com"
        Set-Content "$lane/prospects/$f/email.txt" "To: p$n@example.com`nSubject: Hi`n`nBody $n"
        Add-Company $lane @{ key = "K$n"; name = "EXAMPLE $n" }
        foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane "K$n" $s -Actor engine }
        [pscustomobject]@{ key = "K$n"; folder = $f; channel = 'email'; file = 'email.txt' }
    }
    Approve-TestItems $lane $items
    @{ Lane = $lane; Items = @($items) }
}

$morning = [datetime]'2026-11-02T08:00:00'
$ws = New-TestLane
$a = New-QueueLane $ws 'a' 30
Assert-Equal 30 (Add-ToSendQueue $a.Lane $a.Items -Now $morning) 'thirty items are queued'
$q = Read-SendQueue $a.Lane
$today = @($q | Where-Object { $_.due.StartsWith('2026-11-02') })
Assert-Equal 27 $today.Count 'today takes the cap of 27'
Assert-Equal 3 @($q | Where-Object { $_.due.StartsWith('2026-11-03') }).Count 'three wait for tomorrow'
Assert-True (-not ($today | Where-Object { ([datetime]$_.due).Hour -lt 9 -or ([datetime]$_.due).Hour -ge 20 })) 'every time is between 9:00 and 20:00'
Assert-Equal 0 (Add-ToSendQueue $a.Lane $a.Items -Now $morning) 'queueing again adds nothing'
Assert-Throws { Add-ToSendQueue $a.Lane @([pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'linkedin'; file = 'x' }) -Now $morning } 'LinkedIn is not queued'

# Only approved items are queued: the latest approvals.csv row must be 'approved' for the file as it is now
$wsN = New-TestLane
$na = New-QueueLane $wsN 'na' 1
Remove-Item (Join-Path $na.Lane 'approvals.csv')
Assert-Throws { Add-ToSendQueue $na.Lane $na.Items -Now $morning } 'Add-ToSendQueue refuses an item with no approval'
Assert-Equal 0 @(Read-SendQueue $na.Lane).Count 'an item with no approval is not on the send list'
$nb = New-QueueLane $wsN 'nb' 1
Add-Content "$($nb.Lane)/prospects/p1/email.txt" 'edited after approval'
Assert-Throws { Add-ToSendQueue $nb.Lane $nb.Items -Now $morning } 'Add-ToSendQueue refuses an item edited after approval'
Assert-Equal 0 @(Read-SendQueue $nb.Lane).Count 'an item edited after approval is not on the send list'
$nc = New-QueueLane $wsN 'nc' 1
Add-Approval -LaneDir $nc.Lane -ItemPath "$($nc.Lane)/prospects/p1/email.txt" -Decision rejected
Assert-Throws { Add-ToSendQueue $nc.Lane $nc.Items -Now $morning } 'Add-ToSendQueue refuses an item whose latest decision is rejected'
Assert-Equal 0 @(Read-SendQueue $nc.Lane).Count 'a rejected item is not on the send list'
Add-Approval -LaneDir $nc.Lane -ItemPath "$($nc.Lane)/prospects/p1/email.txt" -Decision approved
Assert-Equal 1 (Add-ToSendQueue $nc.Lane $nc.Items -Now $morning) 'a later approval after a rejection is queued'
$nd = New-QueueLane $wsN 'nd' 2
Remove-Item (Join-Path $nd.Lane 'approvals.csv')
Approve-TestItems $nd.Lane @($nd.Items[0])
Assert-Throws { Add-ToSendQueue $nd.Lane $nd.Items -Now $morning } 'Add-ToSendQueue refuses the whole call when one item is unapproved'
Assert-Equal 0 @(Read-SendQueue $nd.Lane).Count 'nothing is queued when one item is unapproved'

# Due sends: once each, then never again
$ws2 = New-TestLane
$b = New-QueueLane $ws2 'b' 2
Add-ToSendQueue $b.Lane $b.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$script:sent = 0
$lines = Invoke-DueSends $ws2 -Now ([datetime]'2026-11-02T19:59:59') -EmailCaller { param($m) $script:sent++ }
Assert-Equal 1 $script:sent 'one send per run, so overdue items stay spread out'
Invoke-DueSends $ws2 -Now ([datetime]'2026-11-02T19:59:59') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 2 $script:sent 'the next run sends the second'
Assert-Equal 0 @(Read-SendQueue $b.Lane).Count 'sent items leave the queue'
Invoke-DueSends $ws2 -Now ([datetime]'2026-11-02T19:40:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 2 $script:sent 'nothing is sent twice'
$wsE = New-TestLane
$be = New-QueueLane $wsE 'be' 1
Add-ToSendQueue $be.Lane $be.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Add-Content "$($be.Lane)/prospects/p1/email.txt" 'edited after queueing'
$script:sent = 0
Invoke-DueSends $wsE -Now ([datetime]'2026-11-02T19:59:59') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 0 $script:sent 'an item edited after queueing is not sent'
Assert-True ((Read-SendQueue $be.Lane)[0].note -match 'Not approved') 'the edited item stays queued with the reason'

# The stop file
$ws3 = New-TestLane
$c = New-QueueLane $ws3 'c' 1
Add-ToSendQueue $c.Lane $c.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
New-Item -ItemType File -Path (Join-Path $ws3 'send-stop') | Out-Null
$script:sent = 0
Assert-True ((Invoke-DueSends $ws3 -Now ([datetime]'2026-11-02T19:59:00') -EmailCaller { param($m) $script:sent++ }) -match 'stopped') 'the stop file sends nothing'
Assert-Equal 0 $script:sent 'no send while stopped'

# Over the cap at send time: moved to the next day
$ws4 = New-TestLane
$d = New-QueueLane $ws4 'd' 1
Add-ToSendQueue $d.Lane $d.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$row = (Read-SendQueue $d.Lane)[0]
$other = Join-Path $ws4 'lanes/other'; New-Item -ItemType Directory $other | Out-Null
$t = (Get-SgNow).ToString('s')
1..27 | ForEach-Object { [pscustomobject]@{ time = $t; key = "X$_"; folder = ''; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' } } | Export-Csv "$other/sends-whatsapp.csv" -NoTypeInformation
$script:sent = 0
$now = (Get-SgNow).Date.AddHours(19).AddMinutes(59)
$row.due = $now.AddMinutes(-5).ToString('s'); Write-Output $row | Export-Csv (Join-Path $d.Lane 'send-queue.csv') -NoTypeInformation
Invoke-DueSends $ws4 -Now $now -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 0 $script:sent 'a due item over the cap is not sent'
Assert-True ((Read-SendQueue $d.Lane)[0].due.StartsWith($now.Date.AddDays(1).ToString('yyyy-MM-dd'))) 'it moves to the next day'


# send_schedule: now — due at once within the cap, and all due items go in one run
$ws6 = New-TestLane
$g = New-QueueLane $ws6 'g' 3
Add-Content "$($g.Lane)/lane.md" "send_schedule: now"
$noon = [datetime]'2026-11-02T12:00:00'
Add-ToSendQueue $g.Lane $g.Items -Now $noon | Out-Null
Assert-True (-not (Read-SendQueue $g.Lane | Where-Object { [datetime]$_.due -ne $noon })) 'a now lane queues every item for now'
$script:sent = 0
Invoke-DueSends $ws6 -Now $noon -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 3 $script:sent 'a now lane sends every due item in one run'

# A two-message WhatsApp takes two places and keeps both messages on one day
function New-WaQueueLane([string]$Ws, [string]$Name, [switch]$One, [switch]$Three) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/w1/outbox" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    Set-Content "$lane/prospects/w1/contacts.md" "- Mobile: +65 9123 4567"
    Set-Content "$lane/prospects/w1/outbox/whatsapp.txt" "To: 91234567`n`nHi"
    if (-not $One) { Set-Content "$lane/prospects/w1/outbox/whatsapp-2.txt" "To: 91234567`n`nMore?" }
    if ($Three) { Set-Content "$lane/prospects/w1/outbox/whatsapp-3.txt" "To: 91234567`n`nThird" }
    Add-Company $lane @{ key = 'W1'; name = 'EXAMPLE W' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'W1' $s -Actor engine }
    $item = [pscustomobject]@{ key = 'W1'; folder = 'w1'; channel = 'whatsapp'; file = 'outbox/whatsapp.txt' }
    Approve-TestItems $lane @($item)
    @{ Lane = $lane; Item = $item }
}
$ne = New-WaQueueLane $wsN 'ne'
Add-Content "$($ne.Lane)/prospects/w1/outbox/whatsapp-2.txt" 'edited after approval'
Assert-Throws { Add-ToSendQueue $ne.Lane @($ne.Item) -Now $morning } 'Add-ToSendQueue refuses a WhatsApp whose second message was edited after approval'
$nf = New-WaQueueLane $wsN 'nf'
Remove-Item (Join-Path $nf.Lane 'approvals.csv')
Assert-Throws { Add-ToSendQueue $nf.Lane @($nf.Item) -Now $morning } 'Add-ToSendQueue refuses an unapproved WhatsApp'
Assert-Equal 0 (@(Read-SendQueue $ne.Lane).Count + @(Read-SendQueue $nf.Lane).Count) 'no unapproved WhatsApp is on the send list'
function Add-TodayAttempts([string]$Ws, [int]$N) {
    $o = Join-Path $Ws 'lanes/zz-other'; New-Item -ItemType Directory $o -Force | Out-Null
    $t = (Get-SgNow).ToString('s')
    1..$N | ForEach-Object { [pscustomobject]@{ time = $t; key = "X$_"; folder = ''; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' } } | Export-Csv "$o/sends-email.csv" -NoTypeInformation
}
$sgMorning = (Get-SgNow).Date.AddHours(8)

$ws5 = New-TestLane; $e = New-WaQueueLane $ws5 'e'; Add-TodayAttempts $ws5 26
Add-ToSendQueue $e.Lane @($e.Item) -Now $sgMorning | Out-Null
Assert-True ((Read-SendQueue $e.Lane)[0].due.StartsWith($sgMorning.Date.AddDays(1).ToString('yyyy-MM-dd'))) 'with 1 place left, a two-message WhatsApp waits for tomorrow'

$ws6b = New-TestLane; $f = New-WaQueueLane $ws6b 'f'; Add-TodayAttempts $ws6b 25
Add-ToSendQueue $f.Lane @($f.Item) -Now $sgMorning | Out-Null
Assert-True ((Read-SendQueue $f.Lane)[0].due.StartsWith($sgMorning.ToString('yyyy-MM-dd'))) 'with 2 places left, it goes today'

$ws7 = New-TestLane; $g = New-WaQueueLane $ws7 'g' -One; Add-TodayAttempts $ws7 26
Add-ToSendQueue $g.Lane @($g.Item) -Now $sgMorning | Out-Null
Assert-True ((Read-SendQueue $g.Lane)[0].due.StartsWith($sgMorning.ToString('yyyy-MM-dd'))) 'a one-message WhatsApp still takes the last place'

$ws8 = New-TestLane; $h = New-WaQueueLane $ws8 'h'; $hb = New-QueueLane $ws8 'hb' 1
Add-ToSendQueue $h.Lane @($h.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Add-ToSendQueue $hb.Lane $hb.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$script:wa = @(); $script:sent = 0
Invoke-DueSends $ws8 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 1 ([int]($script:wa.Count -eq 2) + [int]($script:sent -eq 1)) 'one run sends either both WhatsApp messages or the email, not both'
Invoke-DueSends $ws8 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 2 $script:wa.Count 'both WhatsApp messages went'
Assert-Equal 0 @(Read-SendQueue $h.Lane).Count 'the sent WhatsApp leaves the queue'
Assert-Equal 0 (Add-ToSendQueue $h.Lane @($h.Item) -Now ([datetime]'2026-11-02T08:00:00')) 'a WhatsApp with both messages sent is not queued again'

$ws9 = New-TestLane; $k = New-WaQueueLane $ws9 'k'
Add-ToSendQueue $k.Lane @($k.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Invoke-DueSends $ws9 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) if ($p -eq '/api/sendText' -and $b.text -eq 'More?') { throw 'refused' } } | Out-Null
Assert-Equal 0 @(Read-SendQueue $k.Lane).Count 'the row leaves the queue after the attempt'
Assert-Equal 1 (Add-ToSendQueue $k.Lane @($k.Item) -Now ([datetime]'2026-11-02T08:00:00')) 'a failed message 2 can be queued again'
$script:wa = @()
Invoke-DueSends $ws9 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $b.text } | Out-Null
Assert-Equal 'More?' ($script:wa -join ',') 'the requeued send sends message 2 only'

$ws10 = New-TestLane; $m = New-WaQueueLane $ws10 'm'
Add-ToSendQueue $m.Lane @($m.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Add-TodayAttempts $ws10 26
$row = (Read-SendQueue $m.Lane)[0]; $now = (Get-SgNow).Date.AddHours(19).AddMinutes(59)
$row.due = $now.AddMinutes(-5).ToString('s'); Write-Output $row | Export-Csv (Join-Path $m.Lane 'send-queue.csv') -NoTypeInformation
$script:wa = @()
Invoke-DueSends $ws10 -Now $now -WhatsAppCaller { param($p, $b) $script:wa += $p } | Out-Null
Assert-Equal 0 $script:wa.Count 'with 26 sent, a due two-message WhatsApp is not sent'
Assert-True ((Read-SendQueue $m.Lane)[0].due.StartsWith($now.Date.AddDays(1).ToString('yyyy-MM-dd'))) 'it moves to the next day'

$ws11 = New-TestLane; $n3 = New-WaQueueLane $ws11 'n' -Three; Add-TodayAttempts $ws11 25
Add-ToSendQueue $n3.Lane @($n3.Item) -Now $sgMorning | Out-Null
Assert-True ((Read-SendQueue $n3.Lane)[0].due.StartsWith($sgMorning.Date.AddDays(1).ToString('yyyy-MM-dd'))) 'with 2 places left, a three-message WhatsApp waits for tomorrow'
$ws12 = New-TestLane; $n4 = New-WaQueueLane $ws12 'p' -Three; Add-TodayAttempts $ws12 24
Add-ToSendQueue $n4.Lane @($n4.Item) -Now $sgMorning | Out-Null
Assert-True ((Read-SendQueue $n4.Lane)[0].due.StartsWith($sgMorning.ToString('yyyy-MM-dd'))) 'with 3 places left, it goes today'
$script:wa = @()
Invoke-DueSends $ws12 -Now $sgMorning.AddHours(11).AddMinutes(59) -WhatsAppCaller { param($p, $b) $script:wa += $b.text } | Out-Null
Assert-Equal 'Hi,More?,Third' ($script:wa -join ',') 'one run sends all three messages in order'

# Two emails to two listed contacts: email.txt, then email-2.txt follow_up_days after Email 1's logged send
function New-TwoEmailLane([string]$Ws, [string]$Name, [string]$To2 = 'b@example.com', [switch]$One) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/t1/outbox" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner`nfollow_up_days: 3"
    Set-Content "$lane/prospects/t1/contacts.md" "- Email: a@example.com`n- Email: b@example.com"
    Set-Content "$lane/prospects/t1/outbox/email.txt" "To: a@example.com`nSubject: Hi`n`nOne"
    $items = @([pscustomobject]@{ key = 'T1'; folder = 't1'; channel = 'email'; file = 'outbox/email.txt' })
    if (-not $One) {
        Set-Content "$lane/prospects/t1/outbox/email-2.txt" "To: $To2`nSubject: Hi`n`nTwo"
        $items += [pscustomobject]@{ key = 'T1'; folder = 't1'; channel = 'email'; file = 'outbox/email-2.txt' }
    }
    Add-Company $lane @{ key = 'T1'; name = 'EXAMPLE T' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'T1' $s -Actor engine }
    Approve-TestItems $lane $items
    @{ Lane = $lane; Items = $items }
}
function Set-LogTime([string]$Lane, [string]$Time) {
    # Moves Email 1's log rows, and the queued Email 2's due set from them, to a fixed time of day.
    $p = "$Lane/sends-email.csv"; $rows = @(Import-Csv $p); foreach ($r in $rows) { $r.time = $Time }; $rows | Export-Csv $p -NoTypeInformation
    $p = "$Lane/send-queue.csv"; $rows = @(Import-Csv $p); foreach ($r in $rows) { $r.due = $Time }; $rows | Export-Csv $p -NoTypeInformation
}
$sgDay = (Get-SgNow).Date; $ten = $sgDay.AddHours(10).ToString('s')
$mail = { param($m) $script:to += $m.To }

$ws13 = New-TestLane; $t = New-TwoEmailLane $ws13 't'
Assert-Equal 2 (Add-ToSendQueue $t.Lane $t.Items -Now $sgDay.AddHours(8)) 'Email 1 and Email 2 are queued separately'
Assert-True ((Read-SendQueue $t.Lane)[1].due.StartsWith($sgDay.AddDays(3).ToString('yyyy-MM-dd'))) 'Email 2 is queued follow_up_days ahead'
$script:to = @()
Invoke-DueSends $ws13 -Now $sgDay.AddHours(19).AddMinutes(59) -EmailCaller $mail | Out-Null
Set-LogTime $t.Lane $ten
Invoke-DueSends $ws13 -Now $sgDay.AddHours(19).AddMinutes(59) -EmailCaller $mail | Out-Null
Assert-Equal 'a@example.com' ($script:to -join ',') 'Email 1 sends and Email 2 waits'
Assert-Equal 1 (Get-SentToday $ws13) 'Email 1 counts toward the cap'
Invoke-DueSends $ws13 -Now $sgDay.AddDays(3).AddHours(9).AddMinutes(59) -EmailCaller $mail | Out-Null
Assert-Equal 1 $script:to.Count 'Email 2 is not due before follow_up_days after Email 1'
Invoke-DueSends $ws13 -Now $sgDay.AddDays(3).AddHours(10).AddMinutes(1) -EmailCaller $mail | Out-Null
Assert-Equal 'a@example.com,b@example.com' ($script:to -join ',') 'Email 2 goes to its own address once due'
Assert-Equal 2 (Get-SentToday $ws13) 'Email 2 counts toward the cap'
Assert-Equal 0 @(Read-SendQueue $t.Lane).Count 'both leave the queue'

$ws14 = New-TestLane; $u = New-TwoEmailLane $ws14 'u'
Add-ToSendQueue $u.Lane @($u.Items[1]) -Now $sgDay.AddHours(8) | Out-Null
$script:to = @()
Invoke-DueSends $ws14 -Now $sgDay.AddDays(5).AddHours(12) -EmailCaller $mail | Out-Null
Assert-Equal 0 $script:to.Count 'Email 2 is not due while Email 1 has no logged send'
Assert-Equal 1 @(Read-SendQueue $u.Lane).Count 'it stays queued'

$ws15 = New-TestLane; $v = New-TwoEmailLane $ws15 'v' -To2 'a@example.com'
Add-ToSendQueue $v.Lane $v.Items -Now $sgDay.AddHours(8) | Out-Null
$script:to = @()
Invoke-DueSends $ws15 -Now $sgDay.AddHours(19).AddMinutes(59) -EmailCaller $mail | Out-Null
Set-LogTime $v.Lane $ten
Invoke-DueSends $ws15 -Now $sgDay.AddDays(3).AddHours(11) -EmailCaller $mail | Out-Null
Assert-Equal 'a@example.com' ($script:to -join ',') 'Email 2 is refused when it has the same address as Email 1'
Assert-True ((Test-Sendable -LaneDir $v.Lane -Channel email -Key T1 -Folder t1 -Recipient 'a@example.com' -File "$($v.Lane)/prospects/t1/outbox/email-2.txt") -match 'already') 'never two emails to one address'

$ws16 = New-TestLane; $w = New-TwoEmailLane $ws16 'w'
Add-ToSendQueue $w.Lane $w.Items -Now $sgDay.AddHours(8) | Out-Null
$script:to = @()
Invoke-DueSends $ws16 -Now $sgDay.AddHours(19).AddMinutes(59) -EmailCaller $mail | Out-Null
Set-LogTime $w.Lane $ten
New-Item -ItemType File -Path (Join-Path $ws16 'send-stop') | Out-Null
Invoke-DueSends $ws16 -Now $sgDay.AddDays(4).AddHours(12) -EmailCaller $mail | Out-Null
Assert-Equal 1 $script:to.Count 'a stop holds Email 2'
Remove-Item (Join-Path $ws16 'send-stop'); Add-TodayAttempts $ws16 25
Invoke-DueSends $ws16 -Now $sgDay.AddDays(4).AddHours(12) -EmailCaller $mail | Out-Null
Assert-Equal 'a@example.com,b@example.com' ($script:to -join ',') 'on resume, an overdue Email 2 sends as the 27th of the day'

$ws17 = New-TestLane; $x = New-TwoEmailLane $ws17 'x' -One
Assert-Equal 1 (Add-ToSendQueue $x.Lane $x.Items -Now $sgDay.AddHours(8)) 'a one-contact pack queues Email 1 only'
$script:to = @()
Invoke-DueSends $ws17 -Now $sgDay.AddHours(19).AddMinutes(59) -EmailCaller $mail | Out-Null
Assert-Equal 'a@example.com' ($script:to -join ',') 'and sends it unchanged'
Assert-Equal 0 @(Read-SendQueue $x.Lane).Count 'leaving nothing queued'

# Two WhatsApp contacts: whatsapp.txt (+ -2, -3) to WhatsApp 1's number, whatsapp2.txt (+ -2) to WhatsApp 2's, follow_up_days later
function New-TwoWaLane([string]$Ws, [string]$Name, [string]$To2 = '+65 8765 4321') {
    $lane = Join-Path $Ws "lanes/$Name"; $o = "$lane/prospects/v1/outbox"
    New-Item -ItemType Directory -Path $o -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner`nfollow_up_days: 3"
    Set-Content "$lane/prospects/v1/contacts.md" "- Mobile: +65 9123 4567`n- Mobile: +65 8765 4321"
    Set-Content "$o/whatsapp.txt" "To: 91234567`n`nHi"; Set-Content "$o/whatsapp-2.txt" "To: 91234567`n`nMore?"
    Set-Content "$o/whatsapp2.txt" "To: $To2`n`nHello"; Set-Content "$o/whatsapp2-2.txt" "To: $To2`n`nAgain?"
    Add-Company $lane @{ key = 'V1'; name = 'EXAMPLE V' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'V1' $s -Actor engine }
    $items = @('outbox/whatsapp.txt', 'outbox/whatsapp2.txt' | ForEach-Object { [pscustomobject]@{ key = 'V1'; folder = 'v1'; channel = 'whatsapp'; file = $_ } })
    Approve-TestItems $lane $items
    @{ Lane = $lane; Items = $items }
}
function Set-WaLogTime([string]$Lane, [string]$Time) {
    $p = "$Lane/sends-whatsapp.csv"; $rows = @(Import-Csv $p); foreach ($r in $rows) { $r.time = $Time }; $rows | Export-Csv $p -NoTypeInformation
    $p = "$Lane/send-queue.csv"; $rows = @(Import-Csv $p); foreach ($r in $rows) { $r.due = $Time }; $rows | Export-Csv $p -NoTypeInformation
}
$waSend = { param($p, $b) $script:wa += "$($b.chatId)>$($b.text)" }

$ws18 = New-TestLane; $y = New-TwoWaLane $ws18 'y'
Assert-Equal 2 (Add-ToSendQueue $y.Lane $y.Items -Now $sgDay.AddHours(8)) 'WhatsApp 1 and WhatsApp 2 are queued separately'
Assert-True ((Read-SendQueue $y.Lane)[1].due.StartsWith($sgDay.AddDays(3).ToString('yyyy-MM-dd'))) 'WhatsApp 2 is queued follow_up_days ahead'
$script:wa = @()
Invoke-DueSends $ws18 -Now $sgDay.AddHours(19).AddMinutes(59) -WhatsAppCaller $waSend | Out-Null
Set-WaLogTime $y.Lane $ten
Assert-Equal '6591234567@c.us>Hi,6591234567@c.us>More?' ($script:wa -join ',') 'WhatsApp 1 sends both its messages to its own number'
Assert-Equal 2 (Get-SentToday $ws18) 'each WhatsApp 1 message counts toward the cap'
Invoke-DueSends $ws18 -Now $sgDay.AddDays(3).AddHours(9).AddMinutes(59) -WhatsAppCaller $waSend | Out-Null
Assert-Equal 2 $script:wa.Count 'WhatsApp 2 is not due before follow_up_days after WhatsApp 1'
Invoke-DueSends $ws18 -Now $sgDay.AddDays(3).AddHours(10).AddMinutes(1) -WhatsAppCaller $waSend | Out-Null
Assert-Equal '6587654321@c.us>Hello,6587654321@c.us>Again?' (($script:wa | Select-Object -Skip 2) -join ',') 'WhatsApp 2 sends its messages to its own number, never WhatsApp 1''s'
Assert-Equal 4 (Get-SentToday $ws18) 'each WhatsApp 2 message counts toward the cap'
Assert-Equal 0 @(Read-SendQueue $y.Lane).Count 'both leave the queue'

$ws19 = New-TestLane; $z = New-TwoWaLane $ws19 'z'
Add-ToSendQueue $z.Lane @($z.Items[1]) -Now $sgDay.AddHours(8) | Out-Null
$script:wa = @()
Invoke-DueSends $ws19 -Now $sgDay.AddDays(5).AddHours(12) -WhatsAppCaller $waSend | Out-Null
Assert-Equal 0 $script:wa.Count 'WhatsApp 2 is not due while WhatsApp 1 has no logged send'

$ws20 = New-TestLane; $s2 = New-TwoWaLane $ws20 's2' -To2 '9123 4567'
Add-ToSendQueue $s2.Lane $s2.Items -Now $sgDay.AddHours(8) | Out-Null
$script:wa = @()
Invoke-DueSends $ws20 -Now $sgDay.AddHours(19).AddMinutes(59) -WhatsAppCaller $waSend | Out-Null
Set-WaLogTime $s2.Lane $ten
Invoke-DueSends $ws20 -Now $sgDay.AddDays(3).AddHours(11) -WhatsAppCaller $waSend | Out-Null
Assert-Equal 2 $script:wa.Count 'WhatsApp 2 is refused when its number equals WhatsApp 1''s'

$ws21 = New-TestLane; $r2 = New-TwoWaLane $ws21 'r2'
Add-ToSendQueue $r2.Lane $r2.Items -Now $sgDay.AddHours(8) | Out-Null
$script:wa = @()
Invoke-DueSends $ws21 -Now $sgDay.AddHours(19).AddMinutes(59) -WhatsAppCaller $waSend | Out-Null
Set-WaLogTime $r2.Lane $ten
New-Item -ItemType File -Path (Join-Path $ws21 'send-stop') | Out-Null
Invoke-DueSends $ws21 -Now $sgDay.AddDays(4).AddHours(12) -WhatsAppCaller $waSend | Out-Null
Assert-Equal 2 $script:wa.Count 'a stop holds WhatsApp 2'
Remove-Item (Join-Path $ws21 'send-stop'); Add-TodayAttempts $ws21 23
Invoke-DueSends $ws21 -Now $sgDay.AddDays(4).AddHours(12) -WhatsAppCaller $waSend | Out-Null
Assert-Equal 4 $script:wa.Count 'and sends as the 26th and 27th of the day'

# The send list plan (U2): 27 a day across lanes, at most 7 follow-ups, equal lane shares, the engine's pick order
function New-PlanLane([string]$Ws, [string]$Name, [int]$Count, [switch]$Reverse, [switch]$LastUnranked) {
    # Count prospects K1..Kn with email.txt. Rank n (or Count+1-n with -Reverse) in one pick batch; with -LastUnranked the final one has no rank row.
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path $lane -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner`nfollow_up_days: 3"
    $items = foreach ($n in 1..$Count) {
        $f = "p$n"; New-Item -ItemType Directory -Path "$lane/prospects/$f" -Force | Out-Null
        Set-Content "$lane/prospects/$f/email.txt" "To: p$n@example.com`nSubject: Hi`n`nBody $n"
        Add-Company $lane @{ key = "K$n"; name = "EXAMPLE $n" }
        $rank = if ($Reverse) { $Count + 1 - $n } else { $n }
        Set-ProspectStatus $lane "K$n" 'qualified' -Actor engine
        if ($LastUnranked -and $n -eq $Count) { Set-ProspectStatus $lane "K$n" 'selected' -Actor engine } else { Set-ProspectStatus $lane "K$n" 'selected' -Actor engine -Reason "rank $rank" }
        Set-ProspectStatus $lane "K$n" 'pack-ready' -Actor engine
        [pscustomobject]@{ key = "K$n"; folder = $f; channel = 'email'; file = 'email.txt' }
    }
    Approve-TestItems $lane $items
    @{ Lane = $lane; Items = @($items) }
}
function New-FollowUps([string]$Lane, [int]$Count, [datetime]$FirstSent) {
    # Count prospects F1..Fn whose Email 1 went at $FirstSent; returns their Email 2 items.
    $logs = foreach ($n in 1..$Count) {
        $f = "f$n"; New-Item -ItemType Directory -Path "$Lane/prospects/$f" -Force | Out-Null
        Set-Content "$Lane/prospects/$f/email.txt" "To: f$n@example.com`nSubject: Hi`n`nOne"
        Set-Content "$Lane/prospects/$f/email-2.txt" "To: g$n@example.com`nSubject: Hi`n`nTwo"
        [pscustomobject]@{ time = $FirstSent.ToString('s'); key = "F$n"; folder = $f; account = ''; recipient = "f$n@example.com"; file = 'email.txt'; hash = ''; result = 'sent'; error = '' }
    }
    $logs | Export-Csv "$Lane/sends-email.csv" -NoTypeInformation
    $items = @(1..$Count | ForEach-Object { [pscustomobject]@{ key = "F$_"; folder = "f$_"; channel = 'email'; file = 'email-2.txt' } })
    Approve-TestItems $Lane $items
    $items
}
function Get-DueDay($Row) { $Row.due.Substring(0, 10) }
$planNow = [datetime]'2026-11-02T08:00:00'; $d0 = '2026-11-02'; $d1 = '2026-11-03'

# AE1: 30 and 10 first contacts, 9 follow-ups due today: 7 follow-ups + 20 first contacts (10 and 10); the rest later
$wsP = New-TestLane
$pa = New-PlanLane $wsP 'a' 30; $pb = New-PlanLane $wsP 'b' 10
$fu = New-FollowUps $pa.Lane 9 ([datetime]'2026-10-29T10:00:00')
Add-ToSendQueue $pa.Lane ($pa.Items + $fu) -Now $planNow | Out-Null
Add-ToSendQueue $pb.Lane $pb.Items -Now $planNow | Out-Null
$qa = Read-SendQueue $pa.Lane; $qb = Read-SendQueue $pb.Lane
$todayA = @($qa | Where-Object { (Get-DueDay $_) -eq $d0 }); $todayB = @($qb | Where-Object { (Get-DueDay $_) -eq $d0 })
Assert-Equal 7 @($todayA | Where-Object { $_.file -eq 'email-2.txt' }).Count 'AE1: 7 follow-ups go today'
Assert-Equal 10 @($todayA | Where-Object { $_.file -eq 'email.txt' }).Count 'AE1: 10 first contacts from lane a go today'
Assert-Equal 10 $todayB.Count 'AE1: 10 first contacts from lane b go today'
Assert-Equal 2 @($qa | Where-Object { $_.file -eq 'email-2.txt' -and (Get-DueDay $_) -eq $d1 }).Count 'AE1: the other 2 follow-ups go tomorrow'
Assert-Equal 20 @($qa | Where-Object { $_.file -eq 'email.txt' -and (Get-DueDay $_) -gt $d0 }).Count 'AE1: 20 first contacts wait for later'
Assert-True (-not ($qa + $qb | Where-Object { ([datetime]$_.due).Hour -lt 9 -or ([datetime]$_.due).Hour -ge 20 })) 'planned times stay between 9:00 and 20:00'

# AE2: the engine's order within a lane: batch, then rank; no rank row goes last
$wsR = New-TestLane
$r = New-PlanLane $wsR 'r' 31 -Reverse -LastUnranked
Add-ToSendQueue $r.Lane $r.Items -Now $planNow | Out-Null
$qr = @{}; foreach ($row in Read-SendQueue $r.Lane) { $qr[$row.key] = $row }
Assert-Equal $d0 (Get-DueDay $qr['K30']) 'AE2: rank 1 goes today'
Assert-Equal $d0 (Get-DueDay $qr['K29']) 'AE2: rank 2 goes today'
Assert-Equal $d0 (Get-DueDay $qr['K4']) 'AE2: rank 27 goes today'
Assert-Equal $d1 (Get-DueDay $qr['K3']) 'AE2: rank 28 goes tomorrow'
Assert-Equal $d1 (Get-DueDay $qr['K1']) 'AE2: rank 30 goes tomorrow'
Assert-Equal $d1 (Get-DueDay $qr['K31']) 'a prospect with no rank row goes last'
Assert-Equal 27 @($qr.Values | Where-Object { (Get-DueDay $_) -eq $d0 }).Count 'the rest of the cap is full today'

# A lane with fewer items gives its unused share to the other lane
$wsS = New-TestLane
$sa = New-PlanLane $wsS 'a' 30; $sb = New-PlanLane $wsS 'b' 3
Add-ToSendQueue $sa.Lane $sa.Items -Now $planNow | Out-Null
Add-ToSendQueue $sb.Lane $sb.Items -Now $planNow | Out-Null
Assert-Equal 3 @(Read-SendQueue $sb.Lane | Where-Object { (Get-DueDay $_) -eq $d0 }).Count 'the small lane sends all 3 today'
Assert-Equal 24 @(Read-SendQueue $sa.Lane | Where-Object { (Get-DueDay $_) -eq $d0 }).Count 'the big lane takes the unused share: 24 today'

# A pinned row keeps its day and counts toward that day's 27
$wsQ = New-TestLane
$q1 = New-PlanLane $wsQ 'a' 30
Add-ToSendQueue $q1.Lane $q1.Items -Now $planNow | Out-Null
$rows = @(Read-SendQueue $q1.Lane)
$rows | Where-Object key -EQ 'K1' | ForEach-Object { $_.due = '2026-11-03T15:00:00'; $_.note = 'pinned' }
$rows | Where-Object key -EQ 'K2' | ForEach-Object { $_.due = '2026-11-02T15:00:00'; $_.note = 'pinned' }
$rows | Export-Csv (Join-Path $q1.Lane 'send-queue.csv') -NoTypeInformation
Update-SendPlan -WorkspaceDir $wsQ -Now $planNow
$qq = @{}; foreach ($row in Read-SendQueue $q1.Lane) { $qq[$row.key] = $row }
Assert-Equal '2026-11-03T15:00:00' $qq['K1'].due 'a pinned row keeps its due (tomorrow)'
Assert-Equal '2026-11-02T15:00:00' $qq['K2'].due 'a pinned row keeps its due (today)'
Assert-Equal 27 @($qq.Values | Where-Object { (Get-DueDay $_) -eq $d0 }).Count 'a pinned row counts toward today''s 27'
Assert-Equal 3 @($qq.Values | Where-Object { (Get-DueDay $_) -eq $d1 }).Count 'pinned and unpinned fill tomorrow'

# Queue writes take the lock
$wsL = New-TestLane
$l1 = New-PlanLane $wsL 'a' 1
$fs = [IO.File]::Open((Join-Path $wsL 'send-queue.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
$job = Start-Job -ScriptBlock { param($m, $lane, $items, $now) Import-Module $m; Add-ToSendQueue $lane $items -Now $now } -ArgumentList (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendQueue.psm1'), $l1.Lane, $l1.Items, $planNow
Start-Sleep -Seconds 3
Assert-Equal 0 @(Read-SendQueue $l1.Lane).Count 'a queue write waits while the lock is held'
$fs.Dispose()
Wait-Job $job -Timeout 60 | Out-Null; Receive-Job $job | Out-Null; Remove-Job $job -Force
Assert-Equal 1 @(Read-SendQueue $l1.Lane).Count 'it goes ahead once the lock is free'

# Move and swap (U3): refused on a full day, pins, survives a re-plan
function Set-QueueRows([string]$Lane, $Rows) { $Rows | Export-Csv (Join-Path $Lane 'send-queue.csv') -NoTypeInformation }
$wsM = New-TestLane
$m1 = New-PlanLane $wsM 'a' 30
Add-ToSendQueue $m1.Lane $m1.Items -Now $planNow | Out-Null
$rows = @(Read-SendQueue $m1.Lane)
foreach ($row in @($rows | Select-Object -First 27)) { $row.due = '2026-11-04T15:00:00'; $row.note = 'pinned' }
Set-QueueRows $m1.Lane $rows
$spare = ($rows | Where-Object { $_.note -ne 'pinned' } | Select-Object -First 1).key
Assert-Throws { Move-SendItem -LaneDir $m1.Lane -Key $spare -Channel email -File 'email.txt' -To '2026-11-04' -Now $planNow } 'a move to a day with 27 pinned is refused'
Assert-True (-not (Read-SendQueue $m1.Lane | Where-Object { $_.key -eq $spare -and $_.note -eq 'pinned' })) 'a refused move pins nothing'
Move-SendItem -LaneDir $m1.Lane -Key $spare -Channel email -File 'email.txt' -To '2026-11-05' -Now $planNow | Out-Null
$mv = Read-SendQueue $m1.Lane | Where-Object key -EQ $spare
Assert-True ($mv.due.StartsWith('2026-11-05') -and $mv.note -eq 'pinned') 'a move to a day with room sets the day and pins the row'
Update-SendPlan -WorkspaceDir $wsM -Now $planNow
$mv = Read-SendQueue $m1.Lane | Where-Object key -EQ $spare
Assert-True ($mv.due.StartsWith('2026-11-05') -and $mv.note -eq 'pinned') 'a pinned row survives a re-plan'
Assert-Throws { Move-SendItem -LaneDir $m1.Lane -Key 'NOPE' -Channel email -File 'email.txt' -To '2026-11-05' -Now $planNow } 'moving an item that is not queued is refused'

# Today's sent counts toward the target day
$wsT = New-TestLane
$t1 = New-PlanLane $wsT 'a' 2
$sgEight = (Get-SgNow).Date.AddHours(8)
Add-ToSendQueue $t1.Lane $t1.Items -Now $sgEight | Out-Null
Add-TodayAttempts $wsT 27
Assert-Throws { Move-SendItem -LaneDir $t1.Lane -Key 'K1' -Channel email -File 'email.txt' -To $sgEight.ToString('yyyy-MM-dd') -Now $sgEight } 'a move to today is refused when 27 already went'

# Swap pins both and exchanges their days
$wsW = New-TestLane
$w1 = New-PlanLane $wsW 'a' 30
Add-ToSendQueue $w1.Lane $w1.Items -Now $planNow | Out-Null
$before = @{}; foreach ($row in Read-SendQueue $w1.Lane) { $before[$row.key] = $row }
$todayKey = ($before.Values | Where-Object { $_.due.StartsWith($d0) } | Select-Object -First 1).key
$laterKey = ($before.Values | Where-Object { $_.due.StartsWith($d1) } | Select-Object -First 1).key
Switch-SendItems -First @{ LaneDir = $w1.Lane; Key = $todayKey; Channel = 'email'; File = 'email.txt' } -Second @{ LaneDir = $w1.Lane; Key = $laterKey; Channel = 'email'; File = 'email.txt' } -Now $planNow | Out-Null
$after = @{}; foreach ($row in Read-SendQueue $w1.Lane) { $after[$row.key] = $row }
Assert-True ($after[$todayKey].due.StartsWith($d1) -and $after[$laterKey].due.StartsWith($d0)) 'a swap exchanges the two days'
Assert-True ($after[$todayKey].note -eq 'pinned' -and $after[$laterKey].note -eq 'pinned') 'a swap pins both rows'
Update-SendPlan -WorkspaceDir $wsW -Now $planNow
$after = @{}; foreach ($row in Read-SendQueue $w1.Lane) { $after[$row.key] = $row }
Assert-True ($after[$todayKey].due.StartsWith($d1) -and $after[$laterKey].due.StartsWith($d0)) 'swapped rows survive a re-plan'
Assert-Equal 27 @($after.Values | Where-Object { $_.due.StartsWith($d0) }).Count 'the 27 still hold after a swap'

# Swap refused when a follow-up would push a day past 7 follow-ups
$wsF = New-TestLane
$f1 = New-PlanLane $wsF 'a' 3
$fuF = New-FollowUps $f1.Lane 8 ([datetime]'2026-10-29T10:00:00')
Add-ToSendQueue $f1.Lane ($f1.Items + $fuF) -Now $planNow | Out-Null
$rowsF = @(Read-SendQueue $f1.Lane)
foreach ($row in @($rowsF | Where-Object { $_.file -eq 'email-2.txt' } | Select-Object -First 7)) { $row.due = '2026-11-02T15:00:00'; $row.note = 'pinned' }
$eighth = $rowsF | Where-Object { $_.file -eq 'email-2.txt' -and $_.note -ne 'pinned' } | Select-Object -First 1
$eighth.due = '2026-11-03T15:00:00'; $eighth.note = 'pinned'
$firstC = $rowsF | Where-Object { $_.file -eq 'email.txt' } | Select-Object -First 1
$firstC.due = '2026-11-02T16:00:00'; $firstC.note = 'pinned'
Set-QueueRows $f1.Lane $rowsF
Assert-Throws { Switch-SendItems -First @{ LaneDir = $f1.Lane; Key = $eighth.key; Channel = 'email'; File = 'email-2.txt' } -Second @{ LaneDir = $f1.Lane; Key = $firstC.key; Channel = 'email'; File = 'email.txt' } -Now $planNow } 'a swap that puts an 8th follow-up on a day is refused'

# Portal items (U4)
function Add-TestLogRow([string]$Lane, [string]$Channel, [hashtable]$F) {
    $row = [ordered]@{ time = (Get-SgNow).ToString('s'); key = ''; folder = ''; account = ''; recipient = ''; file = ''; hash = ''; result = ''; error = '' }
    foreach ($k in $F.Keys) { $row[$k] = $F[$k] }
    [pscustomobject]$row | Export-Csv "$Lane/sends-$Channel.csv" -Append -NoTypeInformation
}
function New-PortalItem([string]$Lane, [string]$Key) {
    New-Item -ItemType Directory -Path "$Lane/prospects/$Key" -Force | Out-Null
    [IO.File]::WriteAllBytes("$Lane/prospects/$Key/pack.pdf", [byte[]](1))
    Set-Content "$Lane/prospects/$Key/portal-answers.md" "Attachment: pack.pdf`n`n| Question | Answer |"
    $item = [pscustomobject]@{ key = $Key; folder = $Key; channel = 'portal'; file = 'portal-answers.md' }
    Approve-TestItems $Lane @($item)
    $item
}
$wsO = New-TestLane
$o1 = New-PlanLane $wsO 'a' 1
$po = New-PortalItem $o1.Lane 'K1'
Add-ToSendQueue $o1.Lane ($o1.Items + $po) -Now $planNow | Out-Null
$portalRow = Read-SendQueue $o1.Lane | Where-Object channel -EQ 'portal'
Assert-True ($null -ne $portalRow -and -not $portalRow.due) 'AE3: a portal row with an email has no due'
Assert-Equal 0 @(Get-DuePortalItems -WorkspaceDir $wsO -Now $planNow.AddDays(5)).Count 'AE3: the portal item is not due before the email send is logged'
Add-TestLogRow $o1.Lane 'email' @{ key = 'K1'; folder = 'p1'; file = 'email.txt'; result = 'sent'; time = $planNow.ToString('s') }
$dueP = @(Get-DuePortalItems -WorkspaceDir $wsO -Now $planNow.AddHours(1))
Assert-Equal 1 $dueP.Count 'AE3: the portal item is due once the email send is logged'
Assert-Equal 'K1' $dueP[0].key 'the due portal item names its company'

# A portal-only company takes one slot in its lane share; portal rows never count toward the 27
$wsQ2 = New-TestLane
$qa2 = New-PlanLane $wsQ2 'a' 27
$pOnly = New-PortalItem $qa2.Lane 'PORTAL1'
Add-ToSendQueue $qa2.Lane (@($pOnly) + @($qa2.Items | Select-Object -First 26)) -Now $planNow | Out-Null
$rq = @(Read-SendQueue $qa2.Lane)
$pRow = $rq | Where-Object key -EQ 'PORTAL1'
Assert-True ($pRow.due -and $pRow.due.StartsWith($d0)) 'a portal-only company is given a day (today)'
Assert-Equal 27 @($rq | Where-Object { $_.due.StartsWith($d0) }).Count 'a portal-only company takes one of the 27 first-contact slots'
Assert-Equal 26 @($rq | Where-Object { $_.due.StartsWith($d0) -and $_.channel -eq 'email' }).Count 'so 26 emails fit beside it'
Add-ToSendQueue $qa2.Lane @($qa2.Items[26]) -Now $planNow | Out-Null
Assert-Equal 1 @(Read-SendQueue $qa2.Lane | Where-Object { $_.due.StartsWith($d1) }).Count 'a 28th item (portal counted as a slot) waits for tomorrow'
Add-TestLogRow $qa2.Lane 'portal' @{ key = 'PORTAL1'; folder = 'PORTAL1'; file = 'portal-answers.md'; result = 'attempting' }
Assert-Equal 0 (Get-SentToday $wsQ2) 'portal sends never count toward the legal 27'

# Invoke-DueSends skips portal rows and writes last-run
$wsD = New-TestLane
$dl = New-PlanLane $wsD 'a' 1
Set-Content "$($dl.Lane)/prospects/p1/contacts.md" '- Email: p1@example.com'
$pd = New-PortalItem $dl.Lane 'PORTAL2'
Add-ToSendQueue $dl.Lane (@($pd) + $dl.Items) -Now $planNow | Out-Null
$script:sent = 0
Invoke-DueSends $wsD -Now ([datetime]'2026-11-02T19:59:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 1 $script:sent 'Invoke-DueSends sends the email'
Assert-True ($null -ne (Read-SendQueue $dl.Lane | Where-Object channel -EQ 'portal')) 'Invoke-DueSends leaves the portal row queued'
Assert-True (-not (Read-SendLog $dl.Lane 'portal')) 'Invoke-DueSends sends no portal item'
Assert-True (Test-Path (Join-Path $wsD 'last-run')) 'Invoke-DueSends writes last-run'

# The network send runs outside the queue lock; a row added meanwhile survives the write-back
$wsL = New-TestLane
$ll = New-PlanLane $wsL 'a' 1
Set-Content "$($ll.Lane)/prospects/p1/contacts.md" '- Email: p1@example.com'
Add-ToSendQueue $ll.Lane $ll.Items -Now $planNow | Out-Null
$script:lockFree = $false
Invoke-DueSends $wsL -Now ([datetime]'2026-11-02T19:59:00') -EmailCaller {
    param($m)
    try { $fs = [IO.File]::Open((Join-Path $wsL 'send-queue.lock'), 'OpenOrCreate', 'ReadWrite', 'None'); $fs.Dispose(); $script:lockFree = $true } catch { }
    Add-Content (Join-Path $ll.Lane 'send-queue.csv') 'NEWKEY,pn,email,email.txt,2026-11-05T10:00:00,'
} | Out-Null
Assert-True $script:lockFree 'the queue lock is free while an email is being sent'
Assert-Equal 'NEWKEY' (@(Read-SendQueue $ll.Lane)[0].key) 'a row added during the send survives the write-back, the sent row is gone'

# A stopped sender does not stamp last-run
$wsS = New-TestLane
Set-Content (Join-Path $wsS 'send-stop') ''
Invoke-DueSends $wsS -Now $planNow | Out-Null
Assert-True (-not (Test-Path (Join-Path $wsS 'last-run'))) 'a stopped sender does not write last-run'


# Unit 1: an approval covers the outbox file and the image named on its Attachment line
function New-AttachLane([string]$Ws) {
    $lane = Join-Path $Ws 'lanes/a'; $dir = "$lane/prospects/p1"
    New-Item -ItemType Directory -Path "$dir/outbox" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    Set-Content "$dir/contacts.md" '- Email: p1@example.com'
    Set-Content "$dir/outbox/email.txt" "To: p1@example.com`nSubject: Hi`nAttachment: image.png`n`nBody"
    [IO.File]::WriteAllBytes("$dir/image.png", [byte[]](1, 2, 3))
    Add-Company $lane @{ key = 'K1'; name = 'EXAMPLE 1' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'K1' $s -Actor engine }
    $item = [pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'email'; file = 'outbox/email.txt' }
    Approve-TestItems $lane @($item)
    @{ Lane = $lane; Item = $item; Dir = $dir }
}
$wsAt = New-TestLane
$at = New-AttachLane $wsAt
Assert-Equal 1 (Add-ToSendQueue $at.Lane @($at.Item) -Now $planNow) 'an approved email with its attachment unchanged is queued'
$wsAt2 = New-TestLane
$at2 = New-AttachLane $wsAt2
[IO.File]::WriteAllBytes("$($at2.Dir)/image.png", [byte[]](9, 9, 9))
Assert-Throws { Add-ToSendQueue $at2.Lane @($at2.Item) -Now $planNow } 'an email whose attachment was swapped after approval is refused'
$wsAt3 = New-TestLane
$at3 = New-AttachLane $wsAt3
Add-ToSendQueue $at3.Lane @($at3.Item) -Now $planNow | Out-Null
[IO.File]::WriteAllBytes("$($at3.Dir)/image.png", [byte[]](9, 9, 9))
$script:sent = 0
Invoke-DueSends $wsAt3 -Now ([datetime]'2026-11-02T19:59:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 0 $script:sent 'a queued email whose attachment was swapped after approval is not sent'
$wsAt4 = New-TestLane
$at4 = New-AttachLane $wsAt4
Remove-Item "$($at4.Dir)/image.png"
Assert-Throws { Add-ToSendQueue $at4.Lane @($at4.Item) -Now $planNow } 'an email whose attachment is missing is refused'


# Unit 2: a portal item is due only while approved; its approval covers the pack PDF
function New-PdfPortal([string]$Ws) {
    $l = New-PlanLane $Ws 'a' 1
    $dir = "$($l.Lane)/prospects/K9"; New-Item -ItemType Directory -Path $dir -Force | Out-Null
    [IO.File]::WriteAllBytes("$dir/pack.pdf", [byte[]](1, 2, 3))
    Set-Content "$dir/portal-answers.md" "Attachment: pack.pdf`n`nCover letter text`n`n| Question | Answer |"
    $item = [pscustomobject]@{ key = 'K9'; folder = 'K9'; channel = 'portal'; file = 'portal-answers.md' }
    Approve-TestItems $l.Lane @($item)
    Add-Company $l.Lane @{ key = 'K9'; name = 'EXAMPLE 9' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $l.Lane 'K9' $s -Actor engine }
    @{ Lane = $l.Lane; Item = $item; Dir = $dir }
}
$pdN = New-PdfPortal (New-TestLane)
Set-Content "$($pdN.Dir)/portal-answers.md" "Cover letter text`n`n| Question | Answer |"
Assert-Throws { Add-Approval -LaneDir $pdN.Lane -ItemPath "$($pdN.Dir)/portal-answers.md" -Decision approved } 'a portal-answers.md with no Attachment line cannot be approved'
$wsPd = New-TestLane; $pd1 = New-PdfPortal $wsPd
Add-ToSendQueue $pd1.Lane @($pd1.Item) -Now $planNow | Out-Null
Assert-Equal 1 @(Get-DuePortalItems -WorkspaceDir $wsPd -Now $planNow.AddDays(5)).Count 'an approved portal item is due'
[IO.File]::WriteAllBytes("$($pd1.Dir)/pack.pdf", [byte[]](7, 7))
Assert-Equal 0 @(Get-DuePortalItems -WorkspaceDir $wsPd -Now $planNow.AddDays(5)).Count 'a portal item whose PDF was swapped after approval is not due'
$wsPd2 = New-TestLane; $pd2 = New-PdfPortal $wsPd2
Add-ToSendQueue $pd2.Lane @($pd2.Item) -Now $planNow | Out-Null
Add-Content "$($pd2.Dir)/portal-answers.md" 'edited'
Assert-Equal 0 @(Get-DuePortalItems -WorkspaceDir $wsPd2 -Now $planNow.AddDays(5)).Count 'a portal item whose text was edited after approval is not due'

$unap = @(Get-UnapprovedItems -LaneDir $pd2.Lane -Items @($pd2.Item))
Assert-Equal 1 $unap.Count 'Get-UnapprovedItems returns an item edited after approval'
Assert-Equal 'K9' $unap[0].key 'Get-UnapprovedItems returns the item itself'
$pd3 = New-PdfPortal (New-TestLane)
Assert-Equal 0 @(Get-UnapprovedItems -LaneDir $pd3.Lane -Items @($pd3.Item)).Count 'Get-UnapprovedItems returns nothing for an approved item'


# Unit 3: a direct request is approved after one confirmation: list unapproved, Add-Approval, then queue
$wsD3 = New-TestLane
$d3 = New-QueueLane $wsD3 'a' 2
Set-Content "$($d3.Lane)/prospects/p2/email.txt" "To: p2@example.com`nSubject: Hi`n`nEdited after approval"
$un = @(Get-UnapprovedItems -LaneDir $d3.Lane -Items $d3.Items)
Assert-Equal 1 $un.Count 'only the item changed since approval is listed for confirmation'
Assert-Equal 'K2' $un[0].key 'the listed item is the changed one'
Assert-Throws { Add-ToSendQueue $d3.Lane $d3.Items -Now $morning } 'it is not queued before the owner confirms'
Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -DisableNameChecking
Add-Approval -LaneDir $d3.Lane -ItemPath "$($d3.Lane)/prospects/p2/email.txt" -Decision approved
Assert-Equal 0 @(Get-UnapprovedItems -LaneDir $d3.Lane -Items $d3.Items).Count 'after the owner confirms, nothing is left unapproved'
$wsU = New-TestLane
$u = New-WaQueueLane $wsU 'wu' -One
Remove-Item (Join-Path $u.Lane 'approvals.csv')
Start-Send -LaneDir $u.Lane -Channel whatsapp -Key 'W1' -Folder 'w1' -Recipient '91234567' -File "$($u.Lane)/prospects/w1/outbox/whatsapp.txt" | Out-Null
Complete-Send -LaneDir $u.Lane -Channel whatsapp -Key 'W1' -Result unknown | Out-Null
Assert-Equal 0 @(Get-UnapprovedItems -LaneDir $u.Lane -Items @($u.Item)).Count 'a WhatsApp whose last send is unknown is not put to the owner for approval'
Assert-Equal 2 (Add-ToSendQueue $d3.Lane $d3.Items -Now $morning) 'after approval both items queue'

# A dropped gateway connection stays queued, pinned 30 minutes on; a number not on WhatsApp leaves; a success after a retry leaves
$wsR = New-TestLane; $rq = New-WaQueueLane $wsR 'r' -One
Add-ToSendQueue $rq.Lane @($rq.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Invoke-DueSends $wsR -Now ([datetime]'2026-11-02T06:00:00') | Out-Null   # plans the day once
$row = (Read-SendQueue $rq.Lane)[0]; $row.due = '2026-11-02T09:00:00'; Write-Output $row | Export-Csv (Join-Path $rq.Lane 'send-queue.csv') -NoTypeInformation
$noon = [datetime]'2026-11-02T12:00:00'
Invoke-DueSends $wsR -Now $noon -WhatsAppCaller { param($p, $b) throw 'Connection dropped' } | Out-Null
$kept = @(Read-SendQueue $rq.Lane)
Assert-Equal 1 $kept.Count 'a dropped connection keeps the row'
Assert-Equal 'pinned' $kept[0].note 'the retry row is pinned'
Assert-Equal '2026-11-02T12:30:00' $kept[0].due 'the retry is due 30 minutes on'
$script:wa = @()
Invoke-DueSends $wsR -Now $noon.AddMinutes(10) -WhatsAppCaller { param($p, $b) $script:wa += $p } | Out-Null
Assert-Equal 0 $script:wa.Count 'the retry waits for its time'
Invoke-DueSends $wsR -Now $noon.AddMinutes(31) -WhatsAppCaller { param($p, $b) $script:wa += $p } | Out-Null
Assert-Equal 1 $script:wa.Count 'the retry goes at its time'
Assert-Equal 0 @(Read-SendQueue $rq.Lane).Count 'a successful retry leaves the queue'
$wsN = New-TestLane; $nq = New-WaQueueLane $wsN 'n' -One
Add-ToSendQueue $nq.Lane @($nq.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Invoke-DueSends $wsN -Now ([datetime]'2026-11-02T06:00:00') | Out-Null   # plans the day once
$row = (Read-SendQueue $nq.Lane)[0]; $row.due = '2026-11-02T09:00:00'; Write-Output $row | Export-Csv (Join-Path $nq.Lane 'send-queue.csv') -NoTypeInformation
Invoke-DueSends $wsN -Now $noon -WhatsAppCaller { param($p, $b) throw '(500) no LID found for 6591234567@s.whatsapp.net' } | Out-Null
Assert-Equal 0 @(Read-SendQueue $nq.Lane).Count 'a number not on WhatsApp leaves the queue'
$wsL = New-TestLane; $lq = New-WaQueueLane $wsL 'l' -One
Add-ToSendQueue $lq.Lane @($lq.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Invoke-DueSends $wsL -Now ([datetime]'2026-11-02T06:00:00') | Out-Null   # plans the day once
$row = (Read-SendQueue $lq.Lane)[0]; $row.due = '2026-11-02T09:00:00'; Write-Output $row | Export-Csv (Join-Path $lq.Lane 'send-queue.csv') -NoTypeInformation
Invoke-DueSends $wsL -Now ([datetime]'2026-11-02T19:45:00') -WhatsAppCaller { param($p, $b) throw 'Connection dropped' } | Out-Null
Assert-Equal 0 @(Read-SendQueue $lq.Lane).Count 'a failure at 19:45 is not retried'

Complete-Test
