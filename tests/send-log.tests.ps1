# Tests for scripts/outreach-send/SendLog.psm1, on invented data only. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Set-TestMaxDay 27

function New-TestSendLane([string]$Ws, [string]$Name, [switch]$NoOwner) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/example-t00test1a" -Force | Out-Null
    Set-Content "$lane/lane.md" -Value $(if ($NoOwner) { '# Lane' } else { "# Lane`nreply_owner: Test Owner" })
    Set-Content "$lane/prospects/example-t00test1a/contacts.md" -Value "- Mobile: 91234567`n- Email: boss@example.com"
    Add-TestCompany $lane @{ key = 'UEN:T00TEST1A'; uen = 'T00TEST1A'; name = 'EXAMPLE PTE. LTD.'; hook_arm = 'A' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'UEN:T00TEST1A' $s -Actor engine }
    $lane
}

$ws = New-TestLane
$lane = New-TestSendLane $ws 'lane-a'
$key = 'UEN:T00TEST1A'; $folder = 'example-t00test1a'
$out = Join-Path $lane "prospects/$folder/email.txt"
Set-Content $out "To: boss@example.com`nSubject: Hello`nBody"

# Checks before a send (R6, R13)
Assert-Equal '' (Test-Sendable $lane email $key $folder 'boss@example.com' $out) 'a clean send may go'
Assert-True ((Test-Sendable $lane email $key $folder 'other@example.com' $out) -match 'not in') 'a recipient not in contacts.md is refused'
Set-Content (Join-Path $lane "prospects/$folder/bad.txt") "Hi [Name]"
Assert-True ((Test-Sendable $lane email $key $folder 'boss@example.com' (Join-Path $lane "prospects/$folder/bad.txt")) -match 'placeholder') 'a bracket placeholder is refused'
Assert-True ((Get-PackFault (Join-Path $lane "prospects/$folder/bad.txt")) -match 'placeholder \[Name\]') 'the pack-fault check names the placeholder'
Assert-Equal '' (Get-PackFault $out) 'a clean text file has no pack fault'
Set-Content (Join-Path $lane "prospects/$folder/card.pdf") 'binary [Name]'
Assert-Equal '' (Get-PackFault (Join-Path $lane "prospects/$folder/card.pdf")) 'a PDF is never a pack fault'
Assert-Equal '' (Get-PackFault (Join-Path $lane 'prospects/missing.txt')) 'a missing file has no pack fault'
Set-Content "$lane/prospects/$folder/contacts.md" "- Email: boss@example.com.sg`n- Mobile: 91234567"
Assert-True ((Test-Sendable $lane email $key $folder 'boss@example.com' $out) -match 'not in') 'part of a longer address does not match'
Set-Content "$lane/prospects/$folder/contacts.md" "- Mobile: 91234567`n- Email: boss@example.com"
Set-Content "$lane/prospects/$folder/contacts.md" "- Mobile: 91234567`n- Email: [Boss](mailto:boss@example.com)"
Assert-Equal '' (Test-Sendable $lane linkedin $key $folder 'boss@example.com') 'a markdown mailto link matches'
Set-Content "$lane/prospects/$folder/contacts.md" "- Mobile: 91234567`n- Email: boss@example.com"
New-Item -ItemType File (Join-Path $ws 'send-stop') | Out-Null
Assert-True ((Test-Sendable $lane linkedin $key $folder 'boss@example.com') -match 'stopped') 'the stop file blocks every channel'
Remove-Item (Join-Path $ws 'send-stop')
# A number in any lane's do-not-contact.csv is never sent to (reply desk, stop requests).
Assert-Equal '' (Test-Sendable $lane whatsapp $key $folder '91234567') 'a mobile not in any do-not-contact.csv may go'
$other = Join-Path $ws 'lanes/lane-b'; New-Item -ItemType Directory $other -Force | Out-Null
[pscustomobject]@{ time = '2026-11-13T10:00:00'; key = 'X'; number = '6591234567'; msg_id = 'm1' } | Export-Csv "$other/do-not-contact.csv" -NoTypeInformation
Assert-True ((Test-Sendable $lane whatsapp $key $folder '+65 9123 4567') -match 'do-not-contact') 'a number blocked in another lane is refused here'
Assert-True ((Test-Sendable $lane whatsapp $key $folder '91234567') -match 'do-not-contact') 'the block matches with or without the country code'
Assert-True ((Test-Sendable $lane whatsapp $key $folder '(65) 9123-4567') -match 'do-not-contact') 'a number written with punctuation is still blocked'
Assert-Equal '' (Test-Sendable $lane email $key $folder 'boss@example.com' $out) 'an email address is unaffected by the block'
Assert-Equal '' (Test-Sendable $lane call $key $folder '91234567') 'a call already made to a blocked number can still be logged'
Set-Content "$other/do-not-contact.csv" "number,number`n91234567,x" -Encoding utf8   # duplicate headers: Import-Csv throws
Assert-True ((Test-Sendable $lane whatsapp $key $folder '91234567') -match 'do-not-contact') 'a corrupt do-not-contact.csv still blocks a number it lists, by raw text'
Set-Content "$other/do-not-contact.csv" "number,number`nnothing,x" -Encoding utf8
Assert-Equal '' (Test-Sendable $lane whatsapp $key $folder '91234567') 'a corrupt do-not-contact.csv that lists nothing does not stop other sends'
Remove-Item "$other/do-not-contact.csv"
$noOwner = New-TestSendLane (New-TestLane) 'lane-x' -NoOwner
Assert-True ((Test-Sendable $noOwner email $key $folder 'boss@example.com') -match 'reply_owner') 'a lane with no reply owner is refused'

# A send, the status move and the duplicate check (R7-R9)
Assert-Equal 'sent' (Invoke-Send $lane email $key $folder 'boss@example.com' $out -Account 'test@example.com' -Sender { }) 'a send that returns is sent'
Assert-Equal 'sent' (Read-Register $lane)[0].status 'the first send moves the prospect to sent'
Assert-Equal 2 @(Read-SendLog $lane email).Count 'an attempting row then a result row'
Assert-True ((Test-Sendable $lane email $key $folder 'boss@example.com' $out) -match 'already sent') 'a second email to the same prospect is refused'
Assert-Equal '' (Test-Sendable $lane linkedin $key $folder 'boss@example.com') 'another channel is still open'

# Failed, unknown and a crash (R10)
$wa = New-TestSendLane (New-TestLane) 'lane-w'
Assert-Equal 'failed' (Invoke-Send $wa whatsapp $key $folder '91234567' -Sender { throw 'refused' }) 'an error is failed'
Assert-Equal '' (Test-Sendable $wa whatsapp $key $folder '91234567') 'a failed send may be tried again'
Assert-Equal 'unknown' (Invoke-Send $wa whatsapp $key $folder '91234567' -Sender { throw [TimeoutException]::new('slow') }) 'a timeout is unknown'
Assert-True ((Test-Sendable $wa whatsapp $key $folder '91234567') -match 'already unknown') 'an unknown send blocks a resend'
Assert-Equal 1 @(Get-OpenSends $wa).Count 'the unknown send is open'
Complete-Send $wa whatsapp $key 'sent' -Actor owner
Assert-Equal 0 @(Get-OpenSends $wa).Count 'resolving frees the channel'

$crash = New-TestSendLane (New-TestLane) 'lane-c'
Start-Send $crash email $key $folder 'boss@example.com'
Assert-True ((Test-Sendable $crash email $key $folder 'boss@example.com') -match 'already attempting') 'an attempting row blocks a resend'

# The shared daily cap across lanes (R5)
$capWs = New-TestLane
$l1 = New-TestSendLane $capWs 'one'; $l2 = New-TestSendLane $capWs 'two'
$today = (Get-SgNow).ToString('s')
$rows = foreach ($i in 1..14) { foreach ($ch in 'email', 'whatsapp') { [pscustomobject]@{ time = $today; key = "K$i-$ch"; folder = 'f'; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' } } }
$rows[0..13] | Export-Csv "$l1/sends-email.csv" -NoTypeInformation
$rows[14..26] | Export-Csv "$l2/sends-whatsapp.csv" -NoTypeInformation
Assert-Equal 27 (Get-SentToday $capWs) 'email and WhatsApp count together across lanes'
Assert-True ((Test-Sendable $l1 email $key $folder 'boss@example.com') -match 'cap') 'the 28th is refused'
Assert-Equal '' (Test-Sendable $l1 linkedin $key $folder 'boss@example.com') 'LinkedIn is outside the cap'

# LinkedIn (KTD1-KTD3, R6-R8): one account, so every lane counts together; settings from rules/sales-plan.md
$liWs = New-TestLane
$m1 = New-TestSendLane $liWs 'one'; $m2 = New-TestSendLane $liWs 'two'
$now = [datetime]'2026-11-11T10:00:00'   # a Wednesday; the week began Monday 2026-11-09
$plan = Join-Path $liWs 'rules/sales-plan.md'
New-Item -ItemType Directory -Path (Split-Path $plan) -Force | Out-Null
$f = { param($n) $p = Join-Path $m1 "prospects/$folder/$n"; Set-Content $p "To: boss@example.com`nHi"; $p }
$note1 = & $f 'linkedin-note-1.txt'; $open1 = & $f 'linkedin-open-1.txt'
$ok = { param($l, $file = '') Test-Sendable $l linkedin $key $folder 'boss@example.com' $file -Now $now }
# Writes an attempt and its result for each (time, key, file, result, error) into a lane's linkedin log.
$put = { param($l, $items) @(foreach ($i in $items) { foreach ($res in 'attempting', $i[3]) { [pscustomobject]@{ time = $i[0]; key = $i[1]; folder = 'f'; account = ''; recipient = 'x'; file = $i[2]; hash = ''; result = $res; error = $(if ($res -ne 'attempting') { $i[4] }) } } }) | Export-Csv "$l/sends-linkedin.csv" -NoTypeInformation }
Assert-Equal '' (& $ok $m1 $note1) 'no sales-plan.md means no LinkedIn limit'
Assert-Equal $null (Get-LinkedInSettings $liWs).MessagesDay 'a missing setting is null'
Set-Content $plan "- Limits: ``linkedin_messages_day: 2`` ``linkedin_requests_day: 1`` ``linkedin_messages_week: 3`` ``linkedin_requests_week: 2`` ``linkedin_window: 09:00-18:00`` ``linkedin_gap_minutes: 4-9``"
$s = Get-LinkedInSettings $liWs
Assert-Equal 2 $s.MessagesDay 'messages a day is read from a backticked line holding several settings'
Assert-Equal 3 $s.MessagesWeek 'messages a week'
Assert-Equal 1 $s.RequestsDay 'requests a day'
Assert-Equal 2 $s.RequestsWeek 'requests a week'
Assert-Equal '09:00' $s.WindowStart 'window start'
Assert-Equal '18:00' $s.WindowEnd 'window end'
Assert-Equal 4 $s.GapMinutes 'the gap minimum is the lower number'
Set-Content $plan "linkedin_messages_day: 2`nlinkedin_requests_day: 1`nlinkedin_messages_week: 3`nlinkedin_requests_week: 2`nlinkedin_window: 09:00-18:00`nlinkedin_gap_minutes: 4-9"
Assert-Equal 2 (Get-LinkedInSettings $liWs).MessagesDay 'plain key: value lines are read too'
# Gap and window are tested below; keep them out of the count tests by using a long-ago last attempt and a time inside the window.

# Messages a day, across two lanes: two attempts today (one per lane) reach the limit of 2
& $put $m1 @(, @('2026-11-11T08:00:00', 'K1', 'linkedin-open-1.txt', 'sent', ''))
Assert-Equal '' (& $ok $m1 $open1) 'one message today is under the limit of 2'
& $put $m2 @(, @('2026-11-11T08:10:00', 'K2', 'linkedin-open-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $open1) -match 'messages limit of 2 a day') 'two messages today across lanes reach the day limit'
Assert-Equal '' (& $ok $m1 $note1) 'a request is not counted against the message limit'
Assert-Equal '' (Test-Sendable $m1 email $key $folder 'boss@example.com' -Now $now) 'the LinkedIn limit does not block email'
& $put $m2 @(, @('2026-11-10T08:10:00', 'K2', 'linkedin-open-1.txt', 'sent', ''))
Assert-Equal '' (& $ok $m1 $open1) 'yesterday does not count against the day limit'

# Messages a week: this Mon-Sun week, not last
& $put $m1 @()
& $put $m2 @(@('2026-11-09T08:00:00', 'A', 'linkedin-open-1.txt', 'sent', ''), @('2026-11-10T08:00:00', 'B', 'linkedin-open-1.txt', 'sent', ''), @('2026-11-08T08:00:00', 'C', 'linkedin-open-1.txt', 'sent', ''))
Assert-Equal '' (& $ok $m1 $open1) 'two messages this week, one from last Sunday ignored, is under the week limit of 3'
& $put $m2 @(@('2026-11-09T08:00:00', 'A', 'linkedin-open-1.txt', 'sent', ''), @('2026-11-10T08:00:00', 'B', 'linkedin-open-1.txt', 'sent', ''), @('2026-11-10T09:00:00', 'C', 'linkedin-open-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $open1) -match 'messages limit of 3 a week') 'three messages this week reach the week limit'

# Requests: a note is a request
& $put $m2 @(, @('2026-11-11T07:00:00', 'K9', 'linkedin-note-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $note1) -match 'requests limit of 1 a day') 'one request today reaches the day limit of 1'
& $put $m2 @(@('2026-11-09T07:00:00', 'K9', 'linkedin-note-1.txt', 'sent', ''), @('2026-11-10T07:00:00', 'K8', 'linkedin-note-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $note1) -match 'requests limit of 2 a week') 'two requests this week reach the week limit of 2'

# The window and the gap
Remove-Item "$m2/sends-linkedin.csv"
$day = $now.Date
Assert-True ((Test-Sendable $m1 linkedin $key $folder 'boss@example.com' $note1 -Now $day.AddHours(8)) -match 'only between 09:00 and 18:00') 'before the window is refused'
Assert-True ((Test-Sendable $m1 linkedin $key $folder 'boss@example.com' $note1 -Now $day.AddHours(18)) -match 'only between') 'the window end is refused'
Assert-Equal '' (Test-Sendable $m1 linkedin $key $folder 'boss@example.com' $note1 -Now $day.AddHours(17)) 'inside the window goes'
& $put $m2 @(, @('2026-11-11T09:58:00', 'K7', 'linkedin-open-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $note1) -match '4 minutes') 'two minutes after the last send in another lane is inside the gap minimum'
& $put $m2 @(, @('2026-11-11T09:55:00', 'K7', 'linkedin-open-1.txt', 'sent', ''))
Assert-Equal '' (& $ok $m1 $note1) 'five minutes after the last send is past the gap minimum of 4'

# Ramp: the day limit rises with the weeks since the first LinkedIn attempt; InMail has its own day limit
Remove-Item "$m2/sends-linkedin.csv"
Set-Content $plan "linkedin_ramp: 1, 3`nlinkedin_inmail_day: 1"
Assert-Equal @(1, 3) (Get-LinkedInSettings $liWs).Ramp 'the ramp is read as one day figure for each of the first weeks'
Assert-Equal 1 (Get-LinkedInSettings $liWs).InMailDay 'InMail a day is read'
& $put $m2 @(, @('2026-11-11T08:00:00', 'K1', 'linkedin-note-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $note1) -match 'ramp limit of 1 a day') 'in week 1 the ramp caps all LinkedIn items at 1 a day with no other limit set'
& $put $m2 @(, @('2026-11-04T08:00:00', 'K1', 'linkedin-note-1.txt', 'sent', ''))
Assert-Equal '' (& $ok $m1 $note1) 'in week 2 the ramp allows 3 a day, and the first attempt was a week ago'
& $put $m2 @(@('2026-11-04T08:00:00', 'K1', 'linkedin-note-1.txt', 'sent', ''), @('2026-11-11T07:00:00', 'K2', 'linkedin-note-1.txt', 'sent', ''), @('2026-11-11T07:10:00', 'K3', 'linkedin-note-1.txt', 'sent', ''), @('2026-11-11T07:20:00', 'K4', 'linkedin-note-1.txt', 'sent', ''))
Assert-True ((& $ok $m1 $note1) -match 'ramp limit of 3 a day') 'in week 2 three items today reach the ramp figure'
$in1 = & $f 'linkedin-inmail-1.txt'
Set-Content $plan "linkedin_inmail_day: 1"
& $put $m2 @(, @('2026-11-11T08:00:00', 'K5', 'linkedin-inmail-1.txt', 'sent', 'credits-left: 40'))
Assert-True ((& $ok $m1 $in1) -match 'InMail limit of 1 a day') 'one InMail today reaches the InMail day limit'
Remove-Item "$m2/sends-linkedin.csv"

# Per recipient: two files for one prospect are two sends; the same file twice is one
Remove-Item "$m2/sends-linkedin.csv"
Set-Content $plan 'nothing here'
Assert-Equal 'sent' (Invoke-Send $m1 linkedin $key $folder 'boss@example.com' $open1 -Sender { 'credits-left: 7' }) 'a LinkedIn item is sent'
Assert-Equal '' (& $ok $m1 $note1) 'a second item for the same prospect may go'
Assert-True ((& $ok $m1 $open1) -match 'already sent') 'the same item twice is refused'

# InMail: once per prospect, and none at 0 credits
$inWs = New-TestLane; $i1 = New-TestSendLane $inWs 'one'; $i2 = New-TestSendLane $inWs 'two'
$mk = { param($n) $p = Join-Path $i1 "prospects/$folder/$n"; Set-Content $p "To: boss@example.com`nHi"; $p }
$im1 = & $mk 'linkedin-inmail-1.txt'; $im2 = & $mk 'linkedin-inmail-2.txt'; $op = & $mk 'linkedin-open-1.txt'
& $put $i2 @(, @('2026-11-10T08:00:00', 'KX', 'linkedin-inmail-1.txt', 'sent', 'credits-left: 0'))
Assert-True ((Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $im1 -Now $now) -match 'credits') 'an InMail at 0 credits (read from another lane) is refused'
Assert-Equal '' (Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $op -Now $now) 'an Open Profile message at 0 credits may go'
& $put $i2 @(@('2026-11-10T08:00:00', 'KX', 'linkedin-inmail-1.txt', 'sent', 'credits-left: 0'), @('2026-11-10T09:00:00', 'KX', 'linkedin-inmail-2.txt', 'sent', 'credits-left: 3'))
Assert-Equal '' (Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $im1 -Now $now) 'the latest credits-left reading counts'
& $put $i2 @(, @('2026-11-10T09:00:00', $key, 'linkedin-inmail-1.txt', 'sent', 'credits-left: 3'))
Assert-True ((Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $im2 -Now $now) -match 'already has an InMail') 'a second InMail to the same prospect is refused'
& $put $i2 @(, @('2026-11-10T09:00:00', $key, 'linkedin-inmail-1.txt', 'failed', 'x'))
Assert-Equal '' (Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $im2 -Now $now) 'a failed InMail does not block another'

# An unknown LinkedIn send in one lane stops LinkedIn in every lane (R8)
& $put $i2 @(, @('2026-11-10T09:00:00', 'KX', 'linkedin-open-1.txt', 'unknown', 'timed out'))
Assert-True ((Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $op -Now $now) -match 'unknown send in lane two') 'unknown in lane two blocks lane one'
Assert-Equal '' (Test-Sendable $i1 email $key $folder 'boss@example.com' -Now $now) 'the unknown LinkedIn send does not block email'
& $put $i2 @(, @('2026-11-10T09:00:00', 'KX', 'linkedin-open-1.txt', 'sent', ''))
Assert-Equal '' (Test-Sendable $i1 linkedin $key $folder 'boss@example.com' $op -Now $now) 'resolving frees LinkedIn in every lane'

# Settings for scheduled runs come from the settings file when the environment lacks them
$sf = Join-Path (New-TestLane) 'settings.json'
Set-Content $sf '{"env":{"TEST_SEND_SETTING":"from-file"}}'
Assert-Equal 'from-file' (Get-SendSetting TEST_SEND_SETTING -SettingsPath $sf -SecretsPath '') 'a missing variable is read from the settings file'
Assert-Throws { Get-SendSetting TEST_SEND_MISSING -SettingsPath $sf -SecretsPath '' } 'a setting set nowhere throws'
$xf = Join-Path (New-TestLane) 'secrets.json'
Set-Content $xf '{"php-new-line":{"TEST_SEND_SETTING":"from-secrets"},"other":{"TEST_SEND_OTHER":"x"}}'
Assert-Equal 'from-secrets' (Get-SendSetting TEST_SEND_SETTING -SettingsPath $sf -SecretsPath $xf) 'the secrets file wins over the settings file'
Assert-Throws { Get-SendSetting TEST_SEND_OTHER -SettingsPath $sf -SecretsPath $xf } 'another project''s section is not read'
$env:TEST_SEND_SETTING = 'from-env'
Assert-Equal 'from-env' (Get-SendSetting TEST_SEND_SETTING -SettingsPath $sf -SecretsPath $xf) 'the environment wins over the secrets file'
Remove-Item Env:TEST_SEND_SETTING

# The lane notify switch (R1): one of four values, else daily
$nWs = New-TestLane; $nl = New-TestSendLane $nWs 'n'
Assert-Equal 'daily' (Get-NotifyMode $nl) 'no notify line is daily'
Assert-Equal 'daily' (Get-NotifyMode (Join-Path $nWs 'lanes/missing')) 'no lane.md is daily'
foreach ($v in 'per-send', 'daily', 'both', 'off') {
    Set-Content "$nl/lane.md" "# Lane`nnotify: $v"
    Assert-Equal $v (Get-NotifyMode $nl) "notify: $v is returned as written"
}
Set-Content "$nl/lane.md" "# Lane`nnotify: Both   "
Assert-Equal 'both' (Get-NotifyMode $nl) 'case and trailing spaces are ignored'
Set-Content "$nl/lane.md" "# Lane`nnotify: sometimes"
Assert-Equal 'daily' (Get-NotifyMode $nl) 'an unrecognised value is daily'
Set-Content "$nl/lane.md" "# Lane`nnotify: per-send please"
Assert-Equal 'per-send' (Get-NotifyMode $nl) 'only the first word counts'
Set-Content "$nl/lane.md" "# Lane`nnotify: both # note"
Assert-Equal 'both' (Get-NotifyMode $nl) 'a trailing comment is ignored'
Set-Content "$nl/lane.md" "# Lane`nreply_owner: Test Owner`nnotify: per-send"
Assert-Equal 'per-send' (Get-NotifyMode $nl) 'the line works anywhere in the file'

# Retry of a temporary WhatsApp fault (R1-R4)
$rw = New-TestSendLane (New-TestLane) 'lane-r'
$noon = (Get-SgNow).Date.AddHours(12)
$drop = 'Connection dropped'; $noLid = 'The remote server returned an error: (500) Internal Server Error. no LID found for 6591234567@s.whatsapp.net'
$bl = New-TestSendLane (New-TestLane) 'lane-b'
Invoke-Send $bl whatsapp $key $folder '91234567' -Sender { $e = [Management.Automation.ErrorRecord]::new([Exception]'Response status code does not indicate success: 500', 'x', 'NotSpecified', $null); $e.ErrorDetails = '{"message":"no LID found for 6591234567@s.whatsapp.net"}'; throw $e } | Out-Null
$bodyErr = (Read-SendLog $bl whatsapp)[-1].error
Assert-True ($bodyErr -match 'no LID') "the gateway's reply body is logged ($bodyErr)"
Assert-Equal $null (Get-RetryAt $bl whatsapp $key '' $bodyErr) 'and it is not retried'
Invoke-Send $rw whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal $noon.AddMinutes(30) (Get-RetryAt $rw whatsapp $key '' $drop -Now $noon) 'a dropped connection is retried 30 minutes on'
Assert-Equal $noon.AddMinutes(30) (Get-RetryAt $rw whatsapp $key '' '(502) Bad Gateway' -Now $noon) 'a 5xx is retried'
Assert-Equal $null (Get-RetryAt $rw whatsapp $key '' $noLid -Now $noon) 'a number not on WhatsApp is not retried'
Assert-Equal $null (Get-RetryAt $rw whatsapp $key '' '(400) Bad Request' -Now $noon) 'a refusal that is not a gateway fault is not retried'
Assert-Equal $null (Get-RetryAt $rw email $key '' $drop -Now $noon) 'email is never retried'
Assert-Equal $null (Get-RetryAt $rw whatsapp $key '' $drop -Now $noon.Date.AddHours(19).AddMinutes(45)) 'a 19:45 failure is not retried'
Assert-Equal $null (Get-RetryAt $rw whatsapp $key '' $drop -Now $noon.Date.AddHours(23).AddMinutes(45)) 'a retry never crosses midnight'
Invoke-Send $rw whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } | Out-Null
Invoke-Send $rw whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal 3 @(Read-SendLog $rw whatsapp | Where-Object result -EQ 'failed').Count 'three failures are logged'
Assert-True ($null -ne (Get-RetryAt $rw whatsapp $key '' $drop -Now $noon)) 'the 3rd failure still gets its 3rd retry'
Invoke-Send $rw whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal $null (Get-RetryAt $rw whatsapp $key '' $drop -Now $noon) 'the 4th failure gets no retry'
Assert-Equal 1 (Get-SentToday (Split-Path (Split-Path $rw -Parent) -Parent)) 'four attempts at one item count once'
Assert-True (Test-AttemptedToday $rw whatsapp $key '') 'the item is marked attempted today'

# A send that clearly never left (the number is not on WhatsApp) gives its daily place back; other failures and the 30-day budget keep it.
$nw = New-TestLane; $nl = New-TestSendLane $nw 'never'
Invoke-Send $nl whatsapp $key $folder '91234567' -Sender { throw '500: no LID found for 6591234567@s.whatsapp.net from server' } | Out-Null
Assert-Equal 0 (Get-SentToday $nw) 'a number not on WhatsApp takes no daily place'
Assert-Equal 1 (Get-SendDays $nw)[(Get-SgNow).ToString('yyyy-MM-dd')] 'the 30-day budget still counts the attempt'
Assert-True (-not (Test-AttemptedToday $nl whatsapp $key '')) 'so sending it again today needs a place'
Invoke-Send $nl email $key $folder 'boss@example.com' -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal 1 (Get-SentToday $nw) 'any other failure keeps its place'
$bw = New-TestLane; $bl = New-TestSendLane $bw 'bad'
$bad = foreach ($i in 1..12) { foreach ($res in 'attempting', 'failed') { [pscustomobject]@{ time = (Get-SgNow).ToString('s'); key = "K$i"; folder = 'f'; account = ''; recipient = ''; file = 'whatsapp.txt'; hash = ''; result = $res; error = $(if ($res -eq 'failed') { 'no LID found' } else { '' }) } } }
$bad | Export-Csv "$bl/sends-whatsapp.csv" -NoTypeInformation
Assert-Equal 2 (Get-SentToday $bw) 'only ten bad numbers a day give their place back'
$bad | Export-Csv "$bl/sends-email.csv" -NoTypeInformation
Assert-Equal 14 (Get-SentToday $bw) 'an email failure keeps its place whatever its text'
# A retried message takes no extra place at the cap
$cw = New-TestLane; $cl = New-TestSendLane $cw 'one'
$capRows = foreach ($i in 1..26) { [pscustomobject]@{ time = (Get-SgNow).ToString('s'); key = "K$i"; folder = 'f'; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' } }
$capRows | Export-Csv "$cl/sends-email.csv" -NoTypeInformation
Invoke-Send $cl whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal 27 (Get-SentToday $cw) 'the 27th place is taken by the first attempt'
Assert-Equal '' (Test-Sendable $cl whatsapp $key $folder '91234567') 'its retry is allowed at the cap'
Assert-Equal 'sent' (Invoke-Send $cl whatsapp $key $folder '91234567' -Sender { }) 'the retry sends'
Assert-Equal 27 (Get-SentToday $cw) 'the retry leaves the day count unchanged'


# A timeout or error is checked at the gateway first: found is sent, missing is failed, no answer keeps today's result
$vw = New-TestSendLane (New-TestLane) 'lane-v1'
Assert-Equal 'sent' (Invoke-Send $vw whatsapp $key $folder '91234567' -Sender { throw [TimeoutException]::new('slow') } -Verifier { 'sent' }) 'a timeout the gateway shows delivered is sent'
Assert-Equal 0 @(Get-OpenSends $vw).Count 'and the channel is not stopped'
$vm = New-TestSendLane (New-TestLane) 'lane-v2'
Assert-Equal 'failed' (Invoke-Send $vm whatsapp $key $folder '91234567' -Sender { throw [TimeoutException]::new('The request timed out') } -Verifier { 'missing' }) 'a timeout the gateway shows missing is failed'
Assert-Equal 0 @(Get-OpenSends $vm).Count 'and it is not an open send'
Assert-True ($null -ne (Get-RetryAt $vm whatsapp $key '' (Read-SendLog $vm whatsapp)[-1].error -Now $noon)) 'a failed timeout is retried like a gateway fault'
$vn = New-TestSendLane (New-TestLane) 'lane-v3'
Assert-Equal 'unknown' (Invoke-Send $vn whatsapp $key $folder '91234567' -Sender { throw [TimeoutException]::new('slow') } -Verifier { }) 'a timeout the gateway cannot settle is unknown'
Assert-Equal 1 @(Get-OpenSends $vn).Count 'and the channel stops'
$vt = New-TestSendLane (New-TestLane) 'lane-v4'
Assert-Equal 'unknown' (Invoke-Send $vt whatsapp $key $folder '91234567' -Sender { throw [TimeoutException]::new('slow') } -Verifier { throw 'gateway down' }) 'a check that throws leaves the timeout unknown'
$ve = New-TestSendLane (New-TestLane) 'lane-v5'
Assert-Equal 'sent' (Invoke-Send $ve whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } -Verifier { 'sent' }) 'an error the gateway shows delivered is sent'
$vf = New-TestSendLane (New-TestLane) 'lane-v6'
Assert-Equal 'failed' (Invoke-Send $vf whatsapp $key $folder '91234567' -Sender { throw 'Connection dropped' } -Verifier { }) 'an error the gateway cannot settle is failed'
$vs = New-TestSendLane (New-TestLane) 'lane-v7'; $script:asked = 0
Assert-Equal 'sent' (Invoke-Send $vs whatsapp $key $folder '91234567' -Sender { } -Verifier { $script:asked++; 'missing' }) 'a send that works is sent'
Assert-Equal 0 $script:asked 'and the gateway is not asked'

# The daily cap: 54 while the 30 days before average under 27, else 27; never past 900 in 30 days or 9,855 in a year (Spam Control Act)
Set-TestMaxDay 54
$capWs = New-TestLane; $today = (Get-SgNow).Date; $laneH = New-TestSendLane $capWs 'lane-h'
function Set-History([int[]]$PerDay) {
    # $PerDay[0] items sent yesterday, $PerDay[1] the day before, and so on.
    @(for ($d = 0; $d -lt $PerDay.Count; $d++) { for ($n = 1; $n -le $PerDay[$d]; $n++) { foreach ($r in 'attempting', 'sent') { [pscustomobject][ordered]@{ time = $today.AddDays(-1 - $d).AddHours(10).ToString('s'); key = "UEN:OLD$d-$n"; folder = ''; account = ''; recipient = ''; file = "email$n.txt"; hash = ''; result = $r; error = '' } } } }) | Export-Csv (Join-Path $laneH 'sends-email.csv') -NoTypeInformation -Encoding utf8
}
Assert-Equal 54 (Get-DailyCap $today $capWs) 'with no sends in the last 30 days a day may send 54'
Set-History (@(27) * 29 + 26)
Assert-Equal 54 (Get-DailyCap $today $capWs) 'one short of a 27 average, it may send 54'
Set-History (@(27) * 30)
Assert-Equal 27 (Get-DailyCap $today $capWs) 'at a 27 average, 27'
Set-History (@(0) * 30 + @(54) * 30)
Assert-Equal 54 (Get-DailyCap $today $capWs) 'sends more than 30 days ago do not count toward the average'
Set-History (@(30) * 29)
Assert-Equal 27 (Get-DailyCap $today $capWs) 'above the average, 27'
Set-History (@(31) * 29)
Assert-Equal 1 (Get-DailyCap $today $capWs) 'never past 900 in 30 days'
Set-History (@(0) * 30 + @(30) * 328 + 12)
Assert-Equal 3 (Get-DailyCap $today $capWs) 'never past 9,855 in a year'
Assert-Equal 27 (Get-DailyCap $today $capWs @{ $today.AddDays(-1).ToString('yyyy-MM-dd') = 810 }) 'places the planner gave earlier days count'
$o54 = Join-Path $laneH 'prospects/example-t00test1a/email.txt'
Set-Content $o54 "To: boss@example.com`nSubject: Hello`nBody"
Set-History (@(31) * 29)
'attempting', 'sent' | ForEach-Object { [pscustomobject][ordered]@{ time = (Get-SgNow).ToString('s'); key = 'UEN:TODAY'; folder = ''; account = ''; recipient = ''; file = 'x.txt'; hash = ''; result = $_; error = '' } } | Export-Csv (Join-Path $laneH 'sends-email.csv') -NoTypeInformation -Encoding utf8 -Append
Assert-True ((Test-Sendable $laneH email 'UEN:T00TEST1A' 'example-t00test1a' 'boss@example.com' $o54) -match 'cap of 1') 'the 901st send in 30 days is refused'
Set-TestMaxDay 27

# WhatsApp warm-up: a day limit from rules/sales-plan.md, across lanes
$wuWs = New-TestLane
$w1 = New-TestSendLane $wuWs 'one'; $w2 = New-TestSendLane $wuWs 'two'
$wuPlan = Join-Path $wuWs 'rules/sales-plan.md'
New-Item -ItemType Directory -Path (Split-Path $wuPlan) -Force | Out-Null
Assert-Equal $null (Get-WhatsAppRamp $wuWs) 'no sales-plan.md means no warm-up'
Set-Content $wuPlan 'nothing here'
Assert-Equal ([int]::MaxValue) (Get-WhatsAppRoom $wuWs) 'no ramp keys means no WhatsApp limit'
Set-Content $wuPlan 'Remember to set whatsapp_ramp for a new number.'
Assert-Equal ([int]::MaxValue) (Get-WhatsAppRoom $wuWs) 'a mention without a key sets no limit'
$today = (Get-SgNow).Date
Set-Content $wuPlan "- ``whatsapp_ramp_start: $($today.AddDays(-2).ToString('yyyy-MM-dd'))`` ``whatsapp_ramp: 0, 0, 2, 5``"
$ramp = Get-WhatsAppRamp $wuWs
Assert-Equal 0 (Get-WhatsAppLimit $ramp $today.AddDays(-1)) 'day 2 of the ramp'
Assert-Equal 2 (Get-WhatsAppLimit $ramp $today) 'day 3 of the ramp'
Assert-Equal 5 (Get-WhatsAppLimit $ramp $today.AddDays(30)) 'the last value holds'
Assert-Equal 0 (Get-WhatsAppLimit $ramp $today.AddDays(-9)) 'nothing goes before the start day'
foreach ($bad in 'whatsapp_ramp: 5, 8', "whatsapp_ramp_start: $($today.ToString('yyyy-MM-dd'))", "whatsapp_ramp: lots`nwhatsapp_ramp_start: $($today.ToString('yyyy-MM-dd'))", "whatsapp_ramp: 15,15;0`nwhatsapp_ramp_start: $($today.ToString('yyyy-MM-dd'))","whatsapp_ramp: 5`nwhatsapp_ramp_start: 2026-13-45") {
    Set-Content $wuPlan $bad
    Assert-Equal 0 (Get-WhatsAppRoom $wuWs) "an unreadable pair allows nothing: $($bad -replace "`n", ' / ')"
}
Set-Content $wuPlan "whatsapp_ramp_start: $($today.ToString('yyyy-MM-dd'))`nwhatsapp_ramp: 1"
$row = { param($res, $err = '') [pscustomobject][ordered]@{ time = (Get-SgNow).ToString('s'); key = 'UEN:OTHER'; folder = 'f'; account = ''; recipient = '6591234567'; file = 'whatsapp.txt'; hash = ''; result = $res; error = $err } }
$wa = Join-Path $w1 "prospects/$folder/whatsapp.txt"; Set-Content $wa "To: 91234567`nHi"
@((& $row 'attempting'), (& $row 'failed' 'Session status is not as expected')) | Export-Csv "$w2/sends-whatsapp.csv" -NoTypeInformation
Assert-Equal 1 (Get-WhatsAppRoom $wuWs) 'a send a logged-out gateway refused takes no warm-up place'
Assert-Equal '' (Test-Sendable $w1 whatsapp $key $folder '91234567' $wa) 'a WhatsApp inside the limit may go'
@((& $row 'attempting'), (& $row 'sent')) | Export-Csv "$w2/sends-whatsapp.csv" -NoTypeInformation
Assert-True ((Test-Sendable $w1 whatsapp $key $folder '91234567' $wa) -match 'warm-up limit') 'a WhatsApp past the limit is refused, counting every lane'
Assert-Equal '' (Test-Sendable $w1 email $key $folder 'boss@example.com') 'the warm-up does not limit email'
Complete-Test
