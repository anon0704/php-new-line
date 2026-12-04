# Tests for scripts/outreach-send/SendQueue.psm1 with mocked callers. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendQueue.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Set-TestMaxDay 27

$env:SENDER_EMAIL = 'sender@example.com'; $env:SENDER_NAME = 'Test Sender'; $env:WAHA_SESSION = 'test'

function New-QueueLane([string]$Ws, [string]$Name, [int]$Count) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path $lane -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    $items = foreach ($n in 1..$Count) {
        $f = "p$n"; New-Item -ItemType Directory -Path "$lane/prospects/$f" -Force | Out-Null
        Set-Content "$lane/prospects/$f/contacts.md" "- Email: p$n@example.com"
        Set-Content "$lane/prospects/$f/email.txt" "To: p$n@example.com`nSubject: Hi`n`nBody $n"
        Add-TestCompany $lane @{ key = "K$n"; name = "EXAMPLE $n"; hook_arm = 'A' }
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
Assert-True (-not ($today | Where-Object { ([datetime]$_.due).Hour -lt 8 -or ([datetime]$_.due).Hour -ge 20 })) 'every time is between 8:00 and 20:00'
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
Start-ChainRun -LaneDir $nc.Lane -RunId test
Add-Approval -LaneDir $nc.Lane -ItemPath "$($nc.Lane)/prospects/p1/email.txt" -Decision rejected
Assert-Throws { Add-ToSendQueue $nc.Lane $nc.Items -Now $morning } 'Add-ToSendQueue refuses an item whose latest decision is rejected'
Assert-Equal 0 @(Read-SendQueue $nc.Lane).Count 'a rejected item is not on the send list'
Start-ChainRun -LaneDir $nc.Lane -RunId test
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
& (Get-Module SendQueue | Select-Object -First 1) { param($l) $q = @(Read-SendQueue $l); foreach ($r in $q) { $r.due = '2026-11-02T09:00:00' }; Write-SendQueue $l $q } $b.Lane
$lines = Invoke-DueSends $ws2 -Now ([datetime]'2026-11-02T12:00:00') -EmailCaller { param($m) $script:sent++ }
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
    Add-TestCompany $lane @{ key = 'W1'; name = 'EXAMPLE W'; hook_arm = 'A' }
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
Assert-Equal 3 ($script:wa.Count + $script:sent) 'one run sends a WhatsApp and an email together: each channel has its own slot'
Invoke-DueSends $ws8 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 2 $script:wa.Count 'both WhatsApp messages went'
Assert-Equal 0 @(Read-SendQueue $h.Lane).Count 'the sent WhatsApp leaves the queue'
Assert-Equal 0 (Add-ToSendQueue $h.Lane @($h.Item) -Now ([datetime]'2026-11-02T08:00:00')) 'a WhatsApp with both messages sent is not queued again'

# A WhatsApp stopped by an unknown send does not take the run's one send from the emails
$wsU = New-TestLane; $u = New-WaQueueLane $wsU 'u'; $ub = New-QueueLane $wsU 'ub' 1
Add-ToSendQueue $u.Lane @($u.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Add-ToSendQueue $ub.Lane $ub.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
[pscustomobject][ordered]@{ time = '2026-11-01T10:00:00'; key = 'OTHER'; folder = ''; account = ''; recipient = '+6591234567'; file = 'whatsapp.txt'; hash = ''; result = 'unknown'; error = 'timeout' } | Export-Csv (Join-Path $u.Lane 'sends-whatsapp.csv') -NoTypeInformation -Encoding utf8
$script:sent = 0
Invoke-DueSends $wsU -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 1 $script:sent 'the email still goes while a WhatsApp is stopped by an unknown send'

$ws9 = New-TestLane; $k = New-WaQueueLane $ws9 'k'
Add-ToSendQueue $k.Lane @($k.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Invoke-DueSends $ws9 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) if ($p -eq '/api/sendText' -and $b.text -eq 'More?') { throw 'refused' } } | Out-Null
$tomorrow = (Get-SgNow).Date.AddDays(1)
Assert-True ((Read-SendQueue $k.Lane)[0].due.StartsWith($tomorrow.ToString('yyyy-MM-dd'))) 'a failed message 2 stays queued for tomorrow'
$script:wa = @()
Invoke-DueSends $ws9 -Now $tomorrow.AddHours(19).AddMinutes(59) -WhatsAppCaller { param($p, $b) $script:wa += $b.text } | Out-Null
Assert-Equal 'More?' ($script:wa -join ',') 'and the retry sends message 2 only'

# A gateway that cannot send: WhatsApps wait in the queue, emails go
$wsO = New-TestLane; $o = New-WaQueueLane $wsO 'o'; $oe = New-QueueLane $wsO 'oe' 1
Add-ToSendQueue $o.Lane @($o.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
Add-ToSendQueue $oe.Lane $oe.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$script:wa = @(); $script:sent = 0; $late = [datetime]'2026-11-02T19:59:59'
$run = { param($state) Invoke-DueSends $wsO -Now $late -SessionCaller { $state }.GetNewClosure() -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null }
& $run 'SCAN_QR_CODE'
Assert-Equal '0,1,1' "$($script:wa.Count),$($script:sent),$(@(Read-SendQueue $o.Lane).Count)" 'logged out: no WhatsApp is tried, the email goes, the WhatsApp row stays'
Assert-Equal 'whatsapp offline' (Get-SendForecast $wsO -Now $late).Held[0].Why 'the forecast shows it held'
& $run 'WORKING'
Assert-Equal 2 $script:wa.Count 'back on, both messages go'

# The gateway losing its session during a send keeps the row, and the try takes no place in the day
$wsP = New-TestLane; $p = New-WaQueueLane $wsP 'p'
Add-ToSendQueue $p.Lane @($p.Item) -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$before = (Read-SendQueue $p.Lane)[0].due
Invoke-DueSends $wsP -Now $late -WhatsAppCaller { param($x, $b) throw '422 {"error": "Session status is not as expected"}' } | Out-Null
Assert-Equal 1 @(Read-SendQueue $p.Lane).Count 'the row survives a lost session'
Assert-True (Test-Path (Join-Path $wsP 'whatsapp-offline')) 'and the channel waits'
Assert-Equal 0 (Get-SentToday $wsP) 'a refused session takes no place in the day'

# A refused recipient leaves the queue; any other email failure stays
$wsR = New-TestLane; $r = New-QueueLane $wsR 'r' 2
Add-ToSendQueue $r.Lane $r.Items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
$fail = { param($m) if ($m.To -eq 'p1@example.com') { throw 'Recipient refused: Mail server refused: 550 no such user' } else { throw 'Mail server refused: 535 login' } }
Invoke-DueSends $wsR -Now $late -EmailCaller $fail | Out-Null
Invoke-DueSends $wsR -Now $late -EmailCaller $fail | Out-Null
Assert-Equal 'K2' (@(Read-SendQueue $r.Lane).key -join ',') 'only the row whose recipient was refused is dropped'

# Items that could never go are refused when queued
$wsQ = New-TestLane; $z = New-QueueLane $wsQ 'z' 1
$bad = { param($change) $i = $z.Items[0].PSObject.Copy(); & $change $i; $i }
Remove-Item (Join-Path $z.Lane 'approvals.csv')
$wrong = & $bad { param($i) $i.key = 'p1' }
Approve-TestItems $z.Lane @($z.Items[0])
Assert-Throws { Add-ToSendQueue $z.Lane @($wrong) -Now $morning } 'a key that is not in the register is refused'
Set-TestHookArm $z.Lane @{ K1 = '' }
Assert-Throws { Add-ToSendQueue $z.Lane $z.Items -Now $morning } 'a company with no hook arm is refused'
Set-TestHookArm $z.Lane @{ K1 = 'A' }
Set-Content "$($z.Lane)/prospects/p1/whatsapp-2.txt" "To: +65 9123 4567`n`nMore"
Approve-TestItems $z.Lane @([pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'email'; file = 'whatsapp-2.txt' })
Assert-Throws { Add-ToSendQueue $z.Lane @([pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'whatsapp'; file = 'whatsapp-2.txt' }) -Now $morning } 'a further message is not queued by itself'

# A first email written email-1.txt goes today; email-2.txt follows it
$wsF = New-TestLane; $fl = New-QueueLane $wsF 'f' 1
Set-Content "$($fl.Lane)/lane.md" "reply_owner: Test Owner`nfollow_up_days: 3"
$two = foreach ($n in 1, 2) { Set-Content "$($fl.Lane)/prospects/p1/email-$n.txt" "To: p1@example.com`nSubject: Hi $n`n`nBody"; [pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'email'; file = "email-$n.txt" } }
Approve-TestItems $fl.Lane $two
Add-ToSendQueue $fl.Lane $two -Now $morning | Out-Null
$f = Get-SendForecast $wsF -Now $morning
Assert-Equal '1,1' "$($f.Ready),$($f.Waiting)" 'email-1 is ready today and email-2 waits for it'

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
    Add-TestCompany $lane @{ key = 'T1'; name = 'EXAMPLE T'; hook_arm = 'A' }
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
    Add-TestCompany $lane @{ key = 'V1'; name = 'EXAMPLE V'; hook_arm = 'A' }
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
        Add-TestCompany $lane @{ key = "K$n"; name = "EXAMPLE $n"; hook_arm = 'A' }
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
        $f = "f$n"; New-Item -ItemType Directory -Path "$Lane/prospects/$f" -Force | Out-Null; Add-TestCompany $Lane @{ key = "F$n"; name = "EXAMPLE F$n"; hook_arm = 'A' }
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
Assert-True (-not ($qa + $qb | Where-Object { ([datetime]$_.due).Hour -lt 8 -or ([datetime]$_.due).Hour -ge 20 })) 'planned times stay between 8:00 and 20:00'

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

# Behind on the 30-day budget, planning lets a day take up to 54
$wsO = New-TestLane
$pO = New-PlanLane $wsO 'a' 60
Set-TestMaxDay 54
Add-ToSendQueue $pO.Lane $pO.Items -Now $planNow | Out-Null
Assert-Equal 54 @(Read-SendQueue $pO.Lane | Where-Object { (Get-DueDay $_) -eq $d0 }).Count 'with no sends in the last 29 days, today takes 54'
Assert-Equal 6 @(Read-SendQueue $pO.Lane | Where-Object { (Get-DueDay $_) -eq $d1 }).Count 'and the rest go tomorrow'
# Places planned for earlier days count toward a later day's 30-day limit
$wsL = New-TestLane; $pL = New-PlanLane $wsL 'a' 120
Set-TestMaxDay 54 100
Add-ToSendQueue $pL.Lane $pL.Items -Now $planNow | Out-Null
$byDay = @(Read-SendQueue $pL.Lane | Group-Object { Get-DueDay $_ } | Sort-Object Name | ForEach-Object Count)
Assert-Equal '54,46' (($byDay | Select-Object -First 2) -join ',') 'the second day takes only what the 30-day limit leaves'
Assert-Equal 100 @(Read-SendQueue $pL.Lane | Where-Object { [datetime](Get-DueDay $_) -lt ([datetime]$d0).AddDays(30) }).Count 'the first 30 days hold the limit and no more'
Set-TestMaxDay 27
# Sends take turns by hook arm, A, B+, B-, A, ...: in each lane's order for the day's places and in the day's times.
$ao = & (Get-Module SendQueue | Select-Object -First 1) { param($x) Get-ArmOrder $x } @('A1', 'A2', 'A3', 'P1', 'N1', 'N2', 'X1' | ForEach-Object { [pscustomobject]@{ Id = $_; Arm = @{ A = 'A'; P = 'B+'; N = 'B-'; X = '' }[$_.Substring(0, 1)] } })
Assert-Equal 'A1,P1,N1,A2,N2,A3,X1' ($ao.Id -join ',') 'arms take turns, an arm with none left is skipped, no arm goes last'
# An arm's weight is its places per turn; a heavier A takes two before B+ and B- take one each.
$sq = Get-Module SendQueue | Select-Object -First 1
$reg = & $sq { (Get-Command Get-HookArmWeight).Module }   # the Register instance SendQueue itself uses
try {
    & $reg { $script:HookArmWeights['A'] = 2 }
    $ao = & $sq { param($x) Get-ArmOrder $x } @('A1', 'A2', 'A3', 'P1', 'N1', 'N2' | ForEach-Object { [pscustomobject]@{ Id = $_; Arm = @{ A = 'A'; P = 'B+'; N = 'B-' }[$_.Substring(0, 1)] } })
} finally { & $reg { $script:HookArmWeights['A'] = 1 } }
Assert-Equal 'A1,A2,P1,N1,A3,N2' ($ao.Id -join ',') 'a weight of 2 gives that arm two places per turn'
$wsI = New-TestLane
$pI = New-PlanLane $wsI 'i' 33
foreach ($n in 28..30) { Set-TestHookArm $pI.Lane @{ "K$n" = 'B+' } }
foreach ($n in 31..33) { Set-TestHookArm $pI.Lane @{ "K$n" = 'B-' } }
Add-ToSendQueue $pI.Lane $pI.Items -Now $planNow | Out-Null
$qi = @{}; foreach ($row in Read-SendQueue $pI.Lane) { $qi[$row.key] = $row }
Assert-True (-not (28..33 | Where-Object { (Get-DueDay $qi["K$_"]) -ne $d0 })) 'B+ and B- items ranked last still get places today'
$order = 'K1', 'K28', 'K31', 'K2', 'K29', 'K32', 'K3', 'K30', 'K33', 'K4'
Assert-True (-not (0..($order.Count - 2) | Where-Object { [datetime]$qi[$order[$_]].due -gt [datetime]$qi[$order[$_ + 1]].due })) 'the day''s times run A, B+, B-, A, B+, B-, ...'

# Queueing more rows later keeps the times already planned; only the new rows get times.
$wsK = New-TestLane
$pK = New-PlanLane $wsK 'kd' 6
foreach ($n in 1..6) { Set-Content "$($pK.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pK.Lane @($pK.Items[0..2]) -Now $planNow | Out-Null
$before = @(Read-SendQueue $pK.Lane | Sort-Object key | ForEach-Object { "$($_.key)=$($_.due)" }) -join ' '
Add-ToSendQueue $pK.Lane @($pK.Items[3..5]) -Now $planNow | Out-Null
$after = @(Read-SendQueue $pK.Lane | Where-Object { $_.key -in @($pK.Items[0..2].key) } | Sort-Object key | ForEach-Object { "$($_.key)=$($_.due)" }) -join ' '
Assert-Equal $before $after 'rows queued earlier keep their planned times when more rows are queued'
Assert-Equal 6 @(Read-SendQueue $pK.Lane | Where-Object { Get-DueDay $_ }).Count 'and every row has a due'

# A queued row whose company has no valid arm is held before it takes the run's one email, and the plan gives it no room.
$wsN = New-TestLane
$pN = New-PlanLane $wsN 'n' 2
foreach ($n in 1, 2) { Set-Content "$($pN.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pN.Lane $pN.Items -Now $planNow | Out-Null
Set-TestHookArm $pN.Lane @{ K1 = '' }
& (Get-Module SendQueue | Select-Object -First 1) {
    param($l) $q = @(Read-SendQueue $l); $q[0].due = '2026-11-02T08:00:00'; $q[1].due = '2026-11-02T08:30:00'; $q[1].note = 'pinned'; Write-SendQueue $l $q
} $pN.Lane
Update-SendPlan -WorkspaceDir $wsN -Now $planNow
Assert-Equal '2026-11-02T08:00:00' (@(Read-SendQueue $pN.Lane) | Where-Object key -EQ 'K1').due 'the plan skips a row with no arm'
$script:sent = 0
$outN = Invoke-DueSends $wsN -Now ([datetime]'2026-11-02T09:00:00') -EmailCaller { param($m) $script:sent++ }
Assert-Equal 1 $script:sent 'a blank-arm row first in the queue does not block the next email'
Assert-True ([bool](@($outN) -match '^held: no hook arm: K1 email')) "the held row is reported ($(@($outN) -join ' | '))"
Assert-True ([bool](@(Read-SendQueue $pN.Lane) | Where-Object key -EQ 'K1')) 'and stays queued'
Assert-Equal 0 @(Read-SendLog $pN.Lane email | Where-Object key -EQ 'K1').Count 'nothing is logged for it'

# A row whose outbox file holds a [placeholder] is held the same way: no room in the plan, no spent send, and it rejoins once the file is clean.
$sqm = Get-Module SendQueue | Select-Object -First 1
$wsP = New-TestLane
$pP = New-PlanLane $wsP 'pf' 28
Add-ToSendQueue $pP.Lane $pP.Items -Now $planNow | Out-Null
Add-Content "$($pP.Lane)/prospects/p1/email.txt" 'Hi [Name]'
& $sqm { param($l) $q = @(Read-SendQueue $l); ($q | Where-Object key -EQ 'K1').due = '2099-01-01T08:00:00'; Write-SendQueue $l $q } $pP.Lane
Update-SendPlan -WorkspaceDir $wsP -Now $planNow
$qp = @(Read-SendQueue $pP.Lane)
Assert-Equal '2099-01-01T08:00:00' ($qp | Where-Object key -EQ 'K1').due 'the plan skips a row whose file has a placeholder'
Assert-Equal 27 @($qp | Where-Object { $_.key -ne 'K1' -and (Get-DueDay $_) -eq $d0 }).Count 'and the row takes no place from today'
Set-Content "$($pP.Lane)/prospects/p1/email.txt" "To: p1@example.com`nSubject: Hi`n`nBody 1"
Update-SendPlan -WorkspaceDir $wsP -Now $planNow
Assert-True ((Get-DueDay (Read-SendQueue $pP.Lane | Where-Object key -EQ 'K1')) -lt '2099') 'the row rejoins planning once its file is clean, with no queue edit'
$wsQ = New-TestLane
$pQ = New-PlanLane $wsQ 'pq' 2
foreach ($n in 1, 2) { Set-Content "$($pQ.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pQ.Lane $pQ.Items -Now $planNow | Out-Null
Add-Content "$($pQ.Lane)/prospects/p1/email.txt" 'Hi [Name]'
& $sqm { param($l) $q = @(Read-SendQueue $l); ($q | Where-Object key -EQ 'K1').due = '2026-11-02T08:00:00'; $k2 = $q | Where-Object key -EQ 'K2'; $k2.due = '2026-11-02T08:30:00'; $k2.note = 'pinned'; Write-SendQueue $l $q } $pQ.Lane
$script:sent = 0
$outQ = Invoke-DueSends $wsQ -Now ([datetime]'2026-11-02T09:00:00') -EmailCaller { param($m) $script:sent++ }
Assert-Equal 1 $script:sent 'a placeholder row first in the queue does not block the next email'
Assert-True ([bool](@($outQ) -match '^held: pack fault: K1 email')) "the held row is reported ($(@($outQ) -join ' | '))"
Assert-Equal 0 @(Read-SendLog $pQ.Lane email | Where-Object key -EQ 'K1').Count 'nothing is logged for it'
$wsW = New-TestLane
$pW = New-WaQueueLane $wsW 'pw'
Add-ToSendQueue $pW.Lane @($pW.Item) -Now $planNow | Out-Null
Add-Content "$($pW.Lane)/prospects/w1/outbox/whatsapp-2.txt" 'Hi [Name]'
& $sqm { param($l) $q = @(Read-SendQueue $l); $q[0].due = '2099-01-01T08:00:00'; Write-SendQueue $l $q } $pW.Lane
Update-SendPlan -WorkspaceDir $wsW -Now $planNow
Assert-Equal '2099-01-01T08:00:00' (Read-SendQueue $pW.Lane)[0].due 'a placeholder only in the second WhatsApp message holds the row'
$pCap = New-PlanLane (New-TestLane) 'pg' 1
Add-ToSendQueue $pCap.Lane $pCap.Items -Now $planNow | Out-Null
$wsG = Split-Path (Split-Path $pCap.Lane -Parent) -Parent
& $sqm { param($l) $q = @(Read-SendQueue $l); $q[0].due = '2026-11-02T08:00:00'; Write-SendQueue $l $q } $pCap.Lane
Update-SendPlan -WorkspaceDir $wsG -Now $planNow
Assert-True (-not (@(Read-SendQueue $pCap.Lane)[0].due -like '2099*')) 'a clean row is planned as before'

# AE3: once 3 B- WhatsApp blocks or reports are on record, a B- WhatsApp is skipped and the B- email still goes.
function New-HookLane([string]$Ws, [string]$Kind, [int]$Incidents, [string]$Arm = 'B-') {
    $lane = Join-Path $Ws 'lanes/hk'
    New-Item -ItemType Directory -Path "$lane/prospects/w4/outbox", "$lane/prospects/e8" -Force | Out-Null
    Set-Content "$lane/lane.md" 'reply_owner: Test Owner'
    Set-Content "$lane/prospects/w4/contacts.md" '- Mobile: +65 9123 4567'
    Set-Content "$lane/prospects/w4/outbox/whatsapp.txt" "To: 91234567`n`nHi"
    Set-Content "$lane/prospects/e8/contacts.md" '- Email: e8@example.com'
    Set-Content "$lane/prospects/e8/email.txt" "To: e8@example.com`nSubject: Hi`n`nBody"
    foreach ($c in @(@('UEN:T00TEST4A', 'w4'), @('UEN:T00TEST8A', 'e8'))) {
        Add-TestCompany $lane @{ key = $c[0]; uen = $c[0].Substring(4); name = "EXAMPLE $($c[1])"; hook_arm = $Arm }
        foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $c[0] $s -Actor engine }
    }
    $items = @([pscustomobject]@{ key = 'UEN:T00TEST4A'; folder = 'w4'; channel = 'whatsapp'; file = 'outbox/whatsapp.txt' },
        [pscustomobject]@{ key = 'UEN:T00TEST8A'; folder = 'e8'; channel = 'email'; file = 'email.txt' })
    Start-ChainRun -LaneDir $lane -RunId test
    foreach ($i in $items) { Add-Approval -LaneDir $lane -ItemPath (Join-Path $lane "prospects/$($i.folder)/$($i.file)") -Decision approved -Named }
    foreach ($n in 1..$Incidents) { Add-HookIncident $lane 'UEN:T00TEST4A' $Kind blocked }
    Add-ToSendQueue $lane $items -Now ([datetime]'2026-11-02T08:00:00') | Out-Null
    $lane
}
$wsH = New-TestLane; $hkLane = New-HookLane $wsH whatsapp 3
$script:wa = @(); $script:sent = 0
Invoke-DueSends $wsH -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 1 $script:sent 'a paused B- WhatsApp does not hold up the B- email'
Assert-Equal 0 $script:wa.Count 'a paused B- WhatsApp does not send'
Assert-Equal 1 @(Read-SendQueue $hkLane | Where-Object channel -EQ 'whatsapp').Count 'the paused WhatsApp stays queued'
Assert-True (-not (@(Read-SendQueue $hkLane) | Where-Object { $_.channel -eq 'whatsapp' -and $_.note })) 'the paused WhatsApp carries no error note'
$wsH2 = New-TestLane; $hkLane2 = New-HookLane $wsH2 whatsapp 2
$script:wa = @(); $script:sent = 0
Invoke-DueSends $wsH2 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Invoke-DueSends $wsH2 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-True ($script:wa.Count -ge 1 -and $script:sent -eq 1) 'below the limit the B- WhatsApp still sends'
$wsH3 = New-TestLane; $hkLane3 = New-HookLane $wsH3 email 3
$script:wa = @(); $script:sent = 0
Invoke-DueSends $wsH3 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Invoke-DueSends $wsH3 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-True ($script:wa.Count -ge 1) 'email incidents do not pause the WhatsApp'
$p = Get-HookPause $hkLane
Assert-True ($p.Count -eq 3 -and $p.Limit -eq 3 -and $p.Paused) 'Get-HookPause reports 3 of 3, paused'
Assert-True (-not (Get-HookPause $hkLane3).Paused) 'email incidents do not count toward the pause'
foreach ($arm in 'A', 'B+') {
    $wsH4 = New-TestLane; $hkLane4 = New-HookLane $wsH4 whatsapp 3 $arm
    $script:wa = @(); $script:sent = 0
    foreach ($i in 1, 2) { Invoke-DueSends $wsH4 -Now ([datetime]'2026-11-02T19:59:59') -WhatsAppCaller { param($p, $b) $script:wa += $p } -EmailCaller { param($m) $script:sent++ } | Out-Null }
    Assert-True (-not (Get-HookPause $hkLane4).Paused -and $script:wa.Count -ge 1) "3 WhatsApp incidents on $arm companies never pause"
}

# The day total: capped sends today plus the cap places still queued for today; held rows and later days do not count.
$wsT = New-TestLane
$pT = New-PlanLane $wsT 't' 5
Add-ToSendQueue $pT.Lane $pT.Items -Now $planNow | Out-Null
Assert-Equal 5 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow) 'five queued for today make a day total of 5'
Add-Content "$($pT.Lane)/prospects/p1/email.txt" 'Hi [Name]'
Assert-Equal 4 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow) 'a row with a placeholder is not counted'
Set-TestHookArm $pT.Lane @{ K2 = '' }
Assert-Equal 3 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow) 'a row with no hook arm is not counted'
& $sqm { param($l) $q = @(Read-SendQueue $l); ($q | Where-Object key -EQ 'K3').due = '2026-11-03T09:00:00'; Write-SendQueue $l $q } $pT.Lane
Assert-Equal 2 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow) 'a row due tomorrow is not counted'
$tNow = (Get-SgNow).ToString('s')
1..3 | ForEach-Object { [pscustomobject][ordered]@{ time = $tNow; key = "X$_"; folder = ''; account = ''; recipient = ''; file = 'email.txt'; hash = ''; result = 'attempting'; error = '' } } | Export-Csv "$($pT.Lane)/sends-email.csv" -NoTypeInformation -Encoding utf8
Assert-Equal 5 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow) 'capped sends logged today are added'
Assert-Equal 3 (Get-DayTotal -WorkspaceDir $wsT -Now $planNow -Depth) 'the queue depth counts rows due on any day, not held rows, and no sends'
$wsU = New-TestLane
$pU = New-WaQueueLane $wsU 'u'
Add-ToSendQueue $pU.Lane @($pU.Item) -Now $planNow | Out-Null
Assert-Equal 2 (Get-DayTotal -WorkspaceDir $wsU -Now $planNow) 'a two-message WhatsApp counts two cap places'
Assert-True ((Test-SendWindowOpen ([datetime]'2026-11-02T19:59:00')) -and (Test-SendWindowOpen ([datetime]'2026-11-02T07:00:00'))) 'the send window is open before the end hour'
Assert-True (-not (Test-SendWindowOpen ([datetime]'2026-11-02T20:00:00'))) 'the send window is closed from the end hour'
$ref = @(Get-RefusedItems -WorkspaceDir $wsT)
Assert-Equal 1 $ref.Count 'one queued row is refused for a pack fault'
Assert-True ($ref[0].Key -eq 'K1' -and $ref[0].Channel -eq 'email' -and $ref[0].Reason -match 'placeholder \[Name\]' -and $ref[0].Reason -notmatch ' in ') 'the refused item names its key, channel and a reason without the file path'
$pins = & $sqm { param($w) Get-DayLoad -WorkspaceDir $w -Day ([datetime]'2026-11-02') -Now ([datetime]'2026-11-02T08:00:00') } $wsT
Assert-True ($pins.W -ge 0) 'the existing Get-DayLoad still answers'

# A row that is refused does not take the run's send, and is not counted in an estimate.
function Set-Due([string]$Lane, [string]$Due) { & (Get-Module SendQueue | Select-Object -First 1) { param($l, $d) $q = @(Read-SendQueue $l); foreach ($r in $q) { $r.due = $d }; Write-SendQueue $l $q } $Lane $Due }
$wsR = New-TestLane
$pR = New-PlanLane $wsR 'rf' 2
foreach ($n in 1, 2) { Set-Content "$($pR.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pR.Lane $pR.Items -Now $planNow | Out-Null
Set-Due $pR.Lane '2026-11-02T09:00:00'
Add-Content "$($pR.Lane)/prospects/p1/email.txt" 'edited after approval'
$script:sent = 0
Invoke-DueSends $wsR -Now ([datetime]'2026-11-02T12:00:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 1 $script:sent 'a refused row does not take the run''s send'
$fR = Get-SendForecast -WorkspaceDir $wsR -Now ([datetime]'2026-11-02T12:00:00')
Assert-Equal 0 $fR.Ready 'a refused row is not counted as able to go'
Assert-True (@($fR.Held | Where-Object { $_.Why -like 'refused: Not approved*' }).Count -eq 1) 'and the estimate says why it is held'

# A refused row gets a fresh try at the next day's first run.
Invoke-DueSends $wsR -Now ([datetime]'2026-11-03T19:59:00') -EmailCaller { param($m) } | Out-Null
Assert-True ([bool](@(Read-SendQueue $pR.Lane) | Where-Object { $_.note -like 'Not approved*' })) 'the new day tries a refused row again'
# An Email 2 whose Email 1 has not gone takes no place today and is not counted.
$wsW1 = New-TestLane
$pW1 = New-TwoEmailLane $wsW1 'aw'
Add-ToSendQueue $pW1.Lane $pW1.Items -Now $planNow | Out-Null
Set-Due $pW1.Lane '2026-11-02T09:00:00'
$fW = Get-SendForecast -WorkspaceDir $wsW1 -Now $planNow
Assert-Equal 1 $fW.Ready 'only Email 1 can go today'
Assert-Equal 1 $fW.Waiting 'Email 2 waits for it'

# Too few runs left for the rows still to go: a run sends up to three a channel.
$wsC = New-TestLane
$pC = New-PlanLane $wsC 'cu' 5
foreach ($n in 1..5) { Set-Content "$($pC.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pC.Lane $pC.Items -Now $planNow | Out-Null
Set-Due $pC.Lane '2026-11-02T09:00:00'
Set-Content "$wsC/send-plan.day" '2026-11-02'
$script:sent = 0
Invoke-DueSends $wsC -Now ([datetime]'2026-11-02T19:40:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 3 $script:sent 'a run catches up when two runs are left for five rows'

# Today short of the cap while later days hold rows: the run pulls them forward.
$wsF = New-TestLane
$pF = New-PlanLane $wsF 'fw' 3
foreach ($n in 1..3) { Set-Content "$($pF.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pF.Lane $pF.Items -Now $planNow | Out-Null
Set-Due $pF.Lane '2026-11-05T09:00:00'
Set-Content "$wsF/send-plan.day" '2026-11-02'
Invoke-DueSends $wsF -Now $planNow -EmailCaller { param($m) } | Out-Null
Assert-Equal 0 @(Read-SendQueue $pF.Lane | Where-Object { $_.due -like '2026-11-05*' }).Count 'later rows are pulled into a short day'
# An unknown WhatsApp the gateway's chat history lists as sent is recorded sent; one it does not list stays unknown.
$wsK2 = New-TestLane
$pK2 = New-WaQueueLane $wsK2 'rs' -One
$waFile = Join-Path $pK2.Lane "prospects/$($pK2.Item.folder)/$($pK2.Item.file)"
$at = (Get-SgNow).AddMinutes(-5).ToString('s')
'attempting', 'unknown' | ForEach-Object { [pscustomobject][ordered]@{ time = $at; key = $pK2.Item.key; folder = $pK2.Item.folder; account = ''; recipient = ''; file = $waFile; hash = ''; result = $_; error = '' } } | Export-Csv "$($pK2.Lane)/sends-whatsapp.csv" -NoTypeInformation -Encoding utf8
$body = (Read-Outbox $waFile).Body
$seen = @{ fromMe = $true; ack = 2; body = 'something else'; timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
Invoke-DueSends $wsK2 -Now $planNow -WhatsAppCaller { param($p, $b) } -VerifyCaller { param($p, $q) [pscustomobject]$seen }.GetNewClosure() | Out-Null
Assert-Equal 1 @(Get-OpenSends $pK2.Lane whatsapp).Count 'an unknown send the gateway does not list stays unknown'
$seen.body = $body
$outK2 = Invoke-DueSends $wsK2 -Now $planNow -WhatsAppCaller { param($p, $b) } -VerifyCaller { param($p, $q) [pscustomobject]$seen }.GetNewClosure()
Assert-Equal 0 @(Get-OpenSends $pK2.Lane whatsapp).Count 'an unknown send the gateway lists as sent is recorded sent'
Assert-True ([bool](@($outK2) -match '^resolved as sent:')) 'and the run says so'
# One still not listed 15 minutes on is failed, kept queued for a later retry and no longer stops WhatsApp.
$wsK3 = New-TestLane
$pK3 = New-WaQueueLane $wsK3 'rf' -One
Add-ToSendQueue $pK3.Lane @($pK3.Item) -Now $planNow | Out-Null
$waFile3 = Join-Path $pK3.Lane "prospects/$($pK3.Item.folder)/$($pK3.Item.file)"
$logK3 = { param($ago) $t = (Get-SgNow).AddMinutes(-$ago).ToString('s'); 'attempting', 'unknown' | ForEach-Object { [pscustomobject][ordered]@{ time = $t; key = $pK3.Item.key; folder = $pK3.Item.folder; account = ''; recipient = ''; file = $waFile3; hash = ''; result = $_; error = '' } } | Export-Csv "$($pK3.Lane)/sends-whatsapp.csv" -NoTypeInformation -Encoding utf8 }
& $logK3 5
Invoke-DueSends $wsK3 -Now $planNow -WhatsAppCaller { param($p, $b) } -VerifyCaller { param($p, $q) } | Out-Null
Assert-Equal 1 @(Read-SendQueue $pK3.Lane).Count 'a run keeps the row of a send still unknown'
# A run killed mid-send leaves only 'attempting': the row stays until it is old enough to resolve.
$rowsK3 = Import-Csv "$($pK3.Lane)/sends-whatsapp.csv"; @($rowsK3)[0] | Export-Csv "$($pK3.Lane)/sends-whatsapp.csv" -NoTypeInformation -Encoding utf8
Invoke-DueSends $wsK3 -Now $planNow -WhatsAppCaller { param($p, $b) } -VerifyCaller { param($p, $q) } | Out-Null
Assert-Equal 1 @(Read-SendQueue $pK3.Lane).Count 'and the row of a send still being attempted'
& $logK3 20
$other = @{ fromMe = $true; ack = 2; body = 'something else'; timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
$outK3 = Invoke-DueSends $wsK3 -Now $planNow -WhatsAppCaller { param($p, $b) } -VerifyCaller { param($p, $q) [pscustomobject]$other }.GetNewClosure()
Assert-True ([bool](@($outK3) -match '^resolved as failed:')) 'an unknown send the gateway still does not list is failed'
Assert-Equal 0 @(Get-OpenSends $pK3.Lane whatsapp).Count 'and no longer open'
Assert-Equal 'pinned' (@(Read-SendQueue $pK3.Lane).note -join ',') 'and its row waits for the retry'
# An email left 'attempting' by a dead run: the Sent folder settles it once it is old; not there is failed and kept for tomorrow.
$wsD = New-TestLane
$pD = New-PlanLane $wsD 'dm' 1
Set-Content "$($pD.Lane)/prospects/p1/contacts.md" '- Email: p1@example.com'
Add-ToSendQueue $pD.Lane $pD.Items -Now $planNow | Out-Null
$fileD = Join-Path $pD.Lane 'prospects/p1/email.txt'
$logD = { param($ago) [pscustomobject][ordered]@{ time = (Get-SgNow).AddMinutes(-$ago).ToString('s'); key = 'K1'; folder = 'p1'; account = ''; recipient = ''; file = $fileD; hash = ''; result = 'attempting'; error = '' } | Export-Csv "$($pD.Lane)/sends-email.csv" -NoTypeInformation -Encoding utf8 }
$noMail = { param($c) if ($c -like 'UID SEARCH*') { @{ Lines = @('* SEARCH'); Literal = $null } } else { @{ Lines = @(); Literal = $null } } }
& $logD 5
Invoke-DueSends $wsD -Now $planNow -EmailCaller { param($m) } -ImapCaller $noMail | Out-Null
Assert-Equal 0 @(Get-OpenSends $pD.Lane email).Count 'a send attempted five minutes ago is not yet open'
Assert-Equal 1 @(Read-SendQueue $pD.Lane).Count 'and its row stays queued'
& $logD 20
$outD = Invoke-DueSends $wsD -Now $planNow -EmailCaller { param($m) } -ImapCaller $noMail
Assert-True ([bool](@($outD) -match '^resolved as failed: K1 email')) 'a dead run the Sent folder does not hold is failed'
Assert-Equal 'pinned' (@(Read-SendQueue $pD.Lane).note -join ',') 'and its row waits for tomorrow'
# The watcher names what is wrong and exits 1.
$wsV = New-TestLane
$pV = New-PlanLane $wsV 'vw' 1
Set-Content "$($pV.Lane)/prospects/p1/contacts.md" '- Email: p1@example.com'
Add-ToSendQueue $pV.Lane $pV.Items -Now $planNow | Out-Null
$outV = Join-Path $wsV 'watch.json'
pwsh -NoProfile -File (Join-Path $PSScriptRoot '..\scripts\outreach-send\Watch-Sends.ps1') -WorkspaceDir $wsV -Now '2026-11-02T12:00:00' -OutFile $outV | Out-Null
Assert-Equal 1 $LASTEXITCODE 'the watcher exits 1 when there is a problem'
$w = Get-Content $outV -Raw | ConvertFrom-Json
Assert-True ([bool](@($w.problems) -match '^today can reach only 1 of ') -and [bool](@($w.problems) -match 'sender has not run')) 'and names the shortfall and the silent sender'
Assert-True (-not [bool](@($w.problems) -match 'expected by now') -or [bool](@($w.problems) -match 'about [0-9] expected|about [1-4][0-9] expected')) 'the pace check expects a share of the cap, not all of it, at midday'
# The watcher says when the refill loop is not running: its log ends in a stop, or went quiet; resting until a later time is running.
$loopLog = Join-Path $wsV 'loop-log.txt'
$loopCase = { param($line, $name) Set-Content $loopLog $line; pwsh -NoProfile -File (Join-Path $PSScriptRoot '..\scripts\outreach-send\Watch-Sends.ps1') -WorkspaceDir $wsV -Now '2026-11-02T12:00:00' -OutFile $outV -LoopLog $loopLog | Out-Null; [bool](@((Get-Content $outV -Raw | ConvertFrom-Json).problems) -match '^the refill loop is not running') }
Assert-True (& $loopCase '2026-11-01 01:15 | stop: the run ended without its closing line' 'stop') 'a loop that stopped is reported'
Assert-True (-not (& $loopCase '2026-11-01 22:00 | rest until 11/03/2026 07:00:00: the target is met (150 of 150)' 'rest')) 'a loop resting until this morning is running'
Assert-True (& $loopCase '2026-11-01 22:00 | rest until 11/02/2026 07:00:00: the target is met (150 of 150)' 'late') 'but one that rested past its wake time by hours is not'
# Catching up never sends a moved or retried (pinned) row before its time.
$wsPn = New-TestLane
$pPn = New-PlanLane $wsPn 'pn' 4
foreach ($n in 1..4) { Set-Content "$($pPn.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pPn.Lane $pPn.Items -Now $planNow | Out-Null
& (Get-Module SendQueue | Select-Object -First 1) { param($l) $q = @(Read-SendQueue $l); foreach ($r in $q) { $r.due = '2026-11-02T19:55:00'; $r.note = 'pinned' }; Write-SendQueue $l $q } $pPn.Lane
Set-Content "$wsPn/send-plan.day" '2026-11-02'
$script:sent = 0
Invoke-DueSends $wsPn -Now ([datetime]'2026-11-02T19:40:00') -EmailCaller { param($m) $script:sent++ } | Out-Null
Assert-Equal 0 $script:sent 'a pinned row is never sent early'

# An unknown email stops the lane's email rows without marking them refused.
$wsUk = New-TestLane
$pUk = New-PlanLane $wsUk 'uk' 3
foreach ($n in 1..3) { Set-Content "$($pUk.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com" }
Add-ToSendQueue $pUk.Lane $pUk.Items -Now $planNow | Out-Null
Set-Due $pUk.Lane '2026-11-02T09:00:00'
$tn = (Get-SgNow).ToString('s')
[pscustomobject][ordered]@{ time = $tn; key = 'ZZ'; folder = ''; account = ''; recipient = ''; file = 'email.txt'; hash = ''; result = 'unknown'; error = '' } | Export-Csv "$($pUk.Lane)/sends-email.csv" -NoTypeInformation -Encoding utf8
Invoke-DueSends $wsUk -Now ([datetime]'2026-11-02T12:00:00') -EmailCaller { param($m) } | Out-Null
Assert-Equal 0 @(Read-SendQueue $pUk.Lane | Where-Object note).Count 'rows behind an unknown send are not marked refused'
Assert-Equal 0 (Get-SendForecast -WorkspaceDir $wsUk -Now ([datetime]'2026-11-02T12:00:00')).Ready 'and are not counted as able to go'
# WhatsApp warm-up: the planner gives a day only its limit, emails fill the rest, and a due run leaves the others waiting unrefused
$wsW = New-TestLane
$pw = New-QueueLane $wsW 'pw' 3
$was = @(foreach ($n in 1..3) {
        Set-Content "$($pw.Lane)/prospects/p$n/contacts.md" "- Email: p$n@example.com`n- Mobile: 9123456$n"
        Set-Content "$($pw.Lane)/prospects/p$n/whatsapp.txt" "To: 9123456$n`nHello $n"
        [pscustomobject]@{ key = "K$n"; folder = "p$n"; channel = 'whatsapp'; file = 'whatsapp.txt' }
    })
Approve-TestItems $pw.Lane $was
New-Item -ItemType Directory -Path "$wsW/rules" -Force | Out-Null
$wuStart = (Get-SgNow).Date
Set-Content "$wsW/rules/sales-plan.md" "whatsapp_ramp_start: $($wuStart.ToString('yyyy-MM-dd'))`nwhatsapp_ramp: 1"
$wuNow = $wuStart.AddHours(8)
Add-ToSendQueue $pw.Lane (@($pw.Items) + $was) -Now $wuNow | Out-Null
$q = Read-SendQueue $pw.Lane
$wuToday = @($q | Where-Object { $_.due.StartsWith($wuStart.ToString('yyyy-MM-dd')) })
Assert-Equal 1 @($wuToday | Where-Object channel -EQ whatsapp).Count 'the planner puts one WhatsApp on a day limited to one'
Assert-Equal 3 @($wuToday | Where-Object channel -EQ email).Count 'and every email still goes today'
& (Get-Module SendQueue | Select-Object -First 1) { param($l, $at) $r = @(Read-SendQueue $l); foreach ($x in $r) { $x.due = $at }; Write-SendQueue $l $r } $pw.Lane $wuStart.AddHours(9).ToString('s')
$f = Get-SendForecast -WorkspaceDir $wsW -Now $wuStart.AddHours(12)
Assert-Equal 4 $f.Ready 'the forecast counts only the WhatsApps the warm-up allows'
Assert-Equal 3 (Get-DayTotal -WorkspaceDir $wsW -Now $wuStart.AddHours(12) -Depth) 'queued WhatsApps do not count toward the refill depth during a warm-up'
Set-Content "$wsW/rules/sales-plan.md" "whatsapp_ramp_start: $($wuStart.ToString('yyyy-MM-dd'))`nwhatsapp_ramp: 0"
$script:wa = 0; $script:em = 0
Invoke-DueSends $wsW -Now $wuStart.AddHours(19).AddMinutes(59) -EmailCaller { param($m) $script:em++ } -WhatsAppCaller { param($p, $b) $script:wa++ } | Out-Null
Assert-Equal 0 $script:wa 'no WhatsApp goes past the warm-up'
Assert-True ($script:em -ge 1) 'an email still goes'
$left = @(Read-SendQueue $pw.Lane | Where-Object channel -EQ whatsapp)
Assert-Equal 3 $left.Count 'the held WhatsApps stay queued'
Assert-Equal 0 @($left | Where-Object note).Count 'and are not marked refused'

# A lane headed by a WhatsApp the warm-up cannot take still gets its emails planned beside another lane
$wsS = New-TestLane
$sa = New-QueueLane $wsS 'sa' 20; $sb = New-QueueLane $wsS 'sb' 30
Set-Content "$($sa.Lane)/prospects/p1/contacts.md" "- Email: p1@example.com`n- Mobile: 91234561"
Set-Content "$($sa.Lane)/prospects/p1/whatsapp.txt" "To: 91234561`nHello"
$sw = [pscustomobject]@{ key = 'K1'; folder = 'p1'; channel = 'whatsapp'; file = 'whatsapp.txt' }
Approve-TestItems $sa.Lane (@($sa.Items) + $sw)
New-Item -ItemType Directory -Path "$wsS/rules" -Force | Out-Null
Set-Content "$wsS/rules/sales-plan.md" "whatsapp_ramp_start: 2026-11-01`nwhatsapp_ramp: 0"
Add-ToSendQueue $sa.Lane (@($sw) + @($sa.Items)) -Now $morning | Out-Null
Add-ToSendQueue $sb.Lane $sb.Items -Now $morning | Out-Null
$saToday = @(Read-SendQueue $sa.Lane | Where-Object { $_.channel -eq 'email' -and $_.due.StartsWith('2026-11-02') }).Count
Assert-True ($saToday -ge 13) "its emails keep an equal share ($saToday of 27)"

# Queue writes take the lock
Complete-Test
