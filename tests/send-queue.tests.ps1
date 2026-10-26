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

Complete-Test
