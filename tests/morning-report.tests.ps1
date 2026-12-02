# Tests for scripts/outreach-send/MorningReport.psm1 with fixture logs and a mocked sender. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\MorningReport.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Set-TestMaxDay 27   # these checks were written for a fixed 27 a day

$env:OWNER_MOBILE = '91234567'
$env:REPORT_TO = '120363000000000000@g.us'

function Add-Csv([string]$Path, $Row) { $Row | Export-Csv -LiteralPath $Path -NoTypeInformation -Encoding utf8 -Append }
function Add-SendRow([string]$Lane, [string]$Channel, [string]$Key, [string]$File, [string]$Time, [string]$Result = 'sent') {
    Add-Csv (Join-Path $Lane "sends-$Channel.csv") ([pscustomobject]@{ time = $Time; key = $Key; folder = "f-$Key"; account = 'a'; recipient = 'r'; file = $File; hash = 'h'; result = $Result; error = '' })
}

$now = [datetime]'2026-11-03T08:30:00'
$y = '2026-11-02T'
$ws = New-TestLane
$a = Join-Path $ws 'lanes/a'; $b = Join-Path $ws 'lanes/b'
New-Item -ItemType Directory -Path $a, $b | Out-Null

# Lane a: K1 email + whatsapp first contact; K2 email first contact; K1 email-2 follow-up; K3 failed email; K4 sent the day before yesterday
Add-SendRow $a email K1 email.txt "${y}10:00:00"
Add-SendRow $a whatsapp K1 whatsapp.txt "${y}10:30:00"
Add-SendRow $a email K2 email.txt "${y}11:00:00"
Add-SendRow $a email K1 email-2.txt "${y}12:00:00"
Add-SendRow $a email K3 email.txt "${y}13:00:00" 'failed'
Add-SendRow $a email K4 email.txt '2026-11-01T10:00:00'
# Lane b: K5 whatsapp first contact, K6 whatsapp2 follow-up, K7 portal application
Add-SendRow $b whatsapp K5 whatsapp.txt "${y}09:15:00"
Add-SendRow $b whatsapp K6 whatsapp2.txt "${y}09:45:00"
Add-SendRow $b portal K7 application.md "${y}14:00:00"
# Replies: one yesterday, one earlier
Add-Csv (Join-Path $a 'prospect-log.csv') ([pscustomobject]@{ time = "${y}15:00:00"; key = 'K1'; from = 'contacted'; to = 'replied'; actor = 'owner'; reason = ''; positive = '' })
Add-Csv (Join-Path $a 'prospect-log.csv') ([pscustomobject]@{ time = '2026-10-30T15:00:00'; key = 'K4'; from = 'contacted'; to = 'replied'; actor = 'owner'; reason = ''; positive = '' })
# Queue: K8 and K10 are due on the report day (K10 is a two-message WhatsApp), K9 later
Add-Csv (Join-Path $a 'send-queue.csv') ([pscustomobject]@{ key = 'K8'; folder = 'f8'; channel = 'email'; file = 'email.txt'; due = '2026-11-03T10:00:00'; note = '' })
Add-Csv (Join-Path $a 'send-queue.csv') ([pscustomobject]@{ key = 'K9'; folder = 'f9'; channel = 'email'; file = 'email.txt'; due = '2026-11-09T10:00:00'; note = '' })
Add-Csv (Join-Path $b 'send-queue.csv') ([pscustomobject]@{ key = 'K10'; folder = 'f10'; channel = 'whatsapp'; file = 'whatsapp.txt'; due = '2026-11-03T11:00:00'; note = '' })

Add-TestCompany $a @{ key = 'K8'; name = 'EXAMPLE 8'; hook_arm = 'A' }
Add-TestCompany $b @{ key = 'K10'; name = 'EXAMPLE 10'; hook_arm = 'A' }
Set-LastRun -WorkspaceDir $ws -Now ([datetime]'2026-11-02T19:50:00')
$t = Get-MorningReport -WorkspaceDir $ws -Now $now
# 4 companies: K1, K2, K5 first contacts and K7's portal application; 3 emails and 3 WhatsApps include the two follow-ups; 2 of 27 places due today (K8, K10)
Assert-Equal (@('*Scheduled today, 3 Nov 2026 (Tues): 2 of 27*', '', '*Outreach report for 2 Nov 2026 (Mon)*', 'Companies reached: 4', 'Total Emails + WhatsApp sent = 6', '', '* Emails sent: 3', '* WhatsApps sent: 3') -join "`n") $t 'the report is exactly the new layout'
Assert-True ($t -notmatch 'Follow-ups|Portal|Responses|Going today') 'the dropped lines are gone'
Assert-True ($t -notmatch '9 Nov') 'nothing about later days'
Assert-True ($t -notmatch 'did not run') 'ran, so no warning'
$wsDays = New-TestLane
$days = 'Sun', 'Mon', 'Tues', 'Wed', 'Thurs', 'Fri', 'Sat'
foreach ($i in 0..6) {   # 2 Nov 2026 is a Monday; the heading names the day before each date
    $d = ([datetime]'2026-11-02').AddDays($i)
    $head = ((Get-MorningReport -WorkspaceDir $wsDays -Now $d.AddHours(8.5)) -split "`n")[0]
    $prev = $d.AddDays(-1)
    Assert-Equal "*Outreach report for $($prev.ToString('d MMM yyyy', [Globalization.CultureInfo]::InvariantCulture)) ($($days[[int]$prev.DayOfWeek]))*" $head "heading day name for $($prev.DayOfWeek)"
}

# AE4: the sender did not run
$ws2 = New-TestLane
New-Item -ItemType Directory -Path (Join-Path $ws2 'lanes/a') | Out-Null
$t2 = Get-MorningReport -WorkspaceDir $ws2 -Now $now
Assert-True ($t2 -match 'did not run') 'missing stamp says the sender did not run'
Assert-True ($t2 -like "*Outreach report for 2 Nov 2026 (Mon)*`n*") 'the did-not-run heading is bold'
Assert-True ($t2 -notmatch 'Emails sent') 'no zeros shown'
Set-LastRun -WorkspaceDir $ws2 -Now ([datetime]'2026-11-01T20:00:00')
Assert-True ((Get-MorningReport -WorkspaceDir $ws2 -Now $now) -match 'did not run') 'stamp before the previous day says it did not run'

# Sending: one WhatsApp to the REPORT_TO group, no send-log row, nothing counted
$before = @(Get-ChildItem -LiteralPath $ws -Recurse -File | ForEach-Object FullName | Sort-Object)
$script:calls = @()
$text = Send-MorningReport -WorkspaceDir $ws -Now $now -Caller { param($p, $b) $script:calls += , @($p, $b) }
$after = @(Get-ChildItem -LiteralPath $ws -Recurse -File | ForEach-Object FullName | Sort-Object)
Assert-Equal 1 $script:calls.Count 'one message sent'
Assert-Equal '/api/sendText' $script:calls[0][0] 'sent as text'
Assert-Equal '120363000000000000@g.us' $script:calls[0][1].chatId 'goes to the REPORT_TO group'
Assert-Equal $text $script:calls[0][1].text 'the message is the report'
$env:REPORT_TO = '98765432'
$null = Send-MorningReport -WorkspaceDir $ws -Now $now -Caller { param($p, $b) $script:calls += , @($p, $b) }
Assert-Equal '6598765432@c.us' $script:calls[1][1].chatId 'a REPORT_TO mobile becomes a chat id'
$env:REPORT_TO = 'abc@g.us'
$null = Send-MorningReport -WorkspaceDir $ws -Now $now -Caller { param($p, $b) $script:calls += , @($p, $b) }
Assert-Equal '6591234567@c.us' $script:calls[2][1].chatId 'a malformed REPORT_TO falls back to OWNER_MOBILE'
Remove-Item Env:REPORT_TO
$settings = Join-Path ([IO.Path]::GetTempPath()) "report-settings-$([guid]::NewGuid()).json"
Set-Content $settings '{"env":{}}'
$null = Send-MorningReport -WorkspaceDir $ws -Now $now -SettingsPath $settings -Caller { param($p, $b) $script:calls += , @($p, $b) }
Assert-Equal '6591234567@c.us' $script:calls[3][1].chatId 'REPORT_TO unset falls back to OWNER_MOBILE'
Remove-Item $settings
$env:REPORT_TO = '120363000000000000@g.us'
Assert-Equal 0 @(Compare-Object $before $after).Count 'no send-log or other file written'
Assert-Equal 0 (Get-SentToday $ws) 'does not count toward the cap'

# The notify switch (R4): per-send and off lanes are left out; both stays in
Set-Content (Join-Path $a 'lane.md') "# Lane`nnotify: per-send"
Set-Content (Join-Path $b 'lane.md') "# Lane`nnotify: both"
$t3 = Get-MorningReport -WorkspaceDir $ws -Now $now
Assert-True ($t3 -match '\* Emails sent: 0\b') 'a per-send lane''s emails are absent'
Assert-True ($t3 -match '\* WhatsApps sent: 2\b') 'a both lane''s whatsapps are present'
Assert-True ($t3 -match 'Companies reached: 2\b') 'a both lane''s portal company still counts as reached'
Assert-True ($t3 -match 'Total Emails \+ WhatsApp sent = 2\b') 'the total is emails plus whatsapps'
Assert-True ($t3 -match '\(Tues\): 1 of 27\*') 'a per-send lane''s queue is absent'
Set-Content (Join-Path $a 'lane.md') "# Lane`nnotify: off"
Set-Content (Join-Path $b 'lane.md') "# Lane`nnotify: per-send"
Assert-Equal $null (Get-MorningReport -WorkspaceDir $ws -Now $now) 'every lane left out gives no report'
$ws3 = New-TestLane
New-Item -ItemType Directory -Path (Join-Path $ws3 'lanes/a') | Out-Null
Set-Content (Join-Path $ws3 'lanes/a/lane.md') "# Lane`nnotify: off"
Assert-True ((Get-MorningReport -WorkspaceDir $ws3 -Now $now) -match 'sender did not run') 'a sender that did not run is reported even when every lane is left out'
$script:calls = @()
$none = Send-MorningReport -WorkspaceDir $ws -Now $now -Caller { param($p, $b) $script:calls += , @($p, $b) }
Assert-Equal 0 $script:calls.Count 'no gateway call when there is no report'
Assert-Equal $null $none 'Send-MorningReport returns nothing'
$ws4 = New-TestLane
Assert-True ((Get-MorningReport -WorkspaceDir $ws4 -Now $now) -match 'did not run') 'a workspace with no lanes keeps today''s output'

# LinkedIn (R9, KTD2): yesterday's sends across lanes and the latest credits-left reading
function Add-LinkedInRow([string]$Lane, [string]$Key, [string]$File, [string]$Time, [string]$Error = '') {
    Add-Csv (Join-Path $Lane 'sends-linkedin.csv') ([pscustomobject]@{ time = $Time; key = $Key; folder = "f-$Key"; account = 'a'; recipient = 'r'; file = $File; hash = 'h'; result = 'sent'; error = $Error })
}
$ws5 = New-TestLane
$c = Join-Path $ws5 'lanes/c'; $d = Join-Path $ws5 'lanes/d'
New-Item -ItemType Directory -Path $c, $d | Out-Null
Add-LinkedInRow $c L1 'linkedin-inmail-1.txt' "${y}09:00:00" 'credits-left: 40'
Add-LinkedInRow $c L2 'linkedin-note-1.txt' "${y}10:00:00"
Add-LinkedInRow $d L3 'linkedin-open-1.txt' "${y}11:00:00" 'credits-left: 38'
Add-LinkedInRow $d L4 'linkedin-inmail-1.txt' '2026-11-01T09:00:00' 'credits-left: 41'
Set-LastRun -WorkspaceDir $ws5 -Now ([datetime]'2026-11-02T19:50:00')
$t5 = Get-MorningReport -WorkspaceDir $ws5 -Now $now
Assert-True ($t5 -match 'LinkedIn sent: 3\b') "linkedin sends yesterday across lanes ($t5)"
Assert-True ($t5 -match 'LinkedIn credits left: 38\b') 'the latest credits reading wins over earlier ones'
Assert-True ($t5 -notmatch 'credits left: (40|41)\b') 'older credits readings are not shown'
Assert-True ($t.Contains('LinkedIn') -eq $false) 'no linkedin rows means no LinkedIn text'

# Linkedin rows only on another day, or with no reading: no LinkedIn part, or no credits part
$ws6 = New-TestLane
$e = Join-Path $ws6 'lanes/e'
New-Item -ItemType Directory -Path $e | Out-Null
Add-LinkedInRow $e L5 'linkedin-note-1.txt' '2026-11-01T09:00:00' 'credits-left: 40'
Add-SendRow $e email K1 email.txt "${y}10:00:00"
Set-LastRun -WorkspaceDir $ws6 -Now ([datetime]'2026-11-02T19:50:00')
Assert-True ((Get-MorningReport -WorkspaceDir $ws6 -Now $now) -notmatch 'LinkedIn') 'linkedin rows only on another day give no LinkedIn text'
Add-LinkedInRow $e L6 'linkedin-note-1.txt' "${y}10:00:00"
$t6 = Get-MorningReport -WorkspaceDir $ws6 -Now $now
Assert-True ($t6 -match 'LinkedIn sent: 1\b') 'one linkedin send yesterday'
Assert-True ($t6 -match 'credits left: 40\b') 'credits reading from an earlier day still shown'

$ws7 = New-TestLane
$f = Join-Path $ws7 'lanes/f'
New-Item -ItemType Directory -Path $f | Out-Null
Add-LinkedInRow $f L7 'linkedin-note-1.txt' "${y}10:00:00"
Set-LastRun -WorkspaceDir $ws7 -Now ([datetime]'2026-11-02T19:50:00')
$t7 = Get-MorningReport -WorkspaceDir $ws7 -Now $now
Assert-True (($t7 -match 'LinkedIn sent: 1\b') -and ($t7 -notmatch 'credits')) 'no credits reading means no credits part'

# Reply desk counts: yesterday's replies, human and auto apart; the line is absent without a replies file.
Assert-True ($t7 -notmatch 'WhatsApp replies') 'no replies.csv means no replies line'
$ws8 = New-TestLane
$g = Join-Path $ws8 'lanes/g'; New-Item -ItemType Directory -Path $g | Out-Null
Add-SendRow $g whatsapp G1 whatsapp.txt "${y}10:00:00"
Set-LastRun -WorkspaceDir $ws8 -Now ([datetime]'2026-11-02T19:50:00')
foreach ($rep in @(@('r1', 'refusal', "${y}11:00:00"), @('r2', 'auto', "${y}11:05:00"), @('r3', 'auto', "${y}12:05:00"), @('r4', 'interest', '2026-10-30T09:00:00'))) {
    Add-Csv (Join-Path $g 'replies.csv') ([pscustomobject]@{ time = $rep[2]; key = 'G1'; folder = 'f'; number = '6591110001'; chat = 'c'; msg_id = $rep[0]; text = 'x'; class = $rep[1] })
}
$t8 = Get-MorningReport -WorkspaceDir $ws8 -Now $now
Assert-True ($t8 -match '\* WhatsApp replies: 1 human, 2 auto') 'yesterday''s replies are counted, human apart from auto, and an older one is left out'

Complete-Test
