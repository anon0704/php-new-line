# Tests for scripts/outreach-send/Send-WhatsApp.psm1 with a mocked caller. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Set-TestMaxDay 27   # these checks were written for a fixed 27 a day

$env:WAHA_SESSION = 'test-session'

function New-WaLane([string]$Name, [string]$Outbox) {
    $lane = Join-Path (New-TestLane) "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/example" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    Set-Content "$lane/prospects/example/contacts.md" "- Mobile: +65 9123 4567"
    Add-TestCompany $lane @{ key = 'K1'; name = 'EXAMPLE'; hook_arm = 'A' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'K1' $s -Actor engine }
    New-Item -ItemType Directory "$lane/prospects/example/outbox" -Force | Out-Null
    Set-Content "$lane/prospects/example/outbox/whatsapp.txt" $Outbox
    $lane
}

Assert-Equal '6591234567@c.us' (ConvertTo-ChatId '9123 4567') 'a local mobile becomes a chat id'
Assert-Throws { ConvertTo-ChatId '6123 4567' } 'a landline is refused'
Assert-Throws { ConvertTo-ChatId '120363000000000000@g.us' } 'a group id is refused as a prospect recipient'
Assert-Equal '120363000000000000@g.us' (ConvertTo-ChatTarget '120363000000000000@g.us') 'a group id is kept as it is'
Assert-Throws { ConvertTo-ChatTarget 'abc@g.us' } 'a malformed group id is refused'

$lane = New-WaLane 'a' "To: 91234567`n`nHi, a quick idea for your month-end."
$script:calls = @()
$r = Send-OutreachWhatsApp $lane K1 example "$lane/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += @{ Path = $p; Body = $b } }
Assert-Equal 'sent' $r 'a text send is sent'
Assert-Equal '/api/sendText' $script:calls[0].Path 'text only uses sendText'
Assert-Equal 'Hi, a quick idea for your month-end.' $script:calls[0].Body.text 'sends the body exactly'
Assert-Equal '6591234567@c.us' $script:calls[0].Body.chatId 'to the To: mobile'
Assert-Throws { Send-OutreachWhatsApp $lane K1 example "$lane/prospects/example/outbox/whatsapp.txt" -Caller { } } 'a second WhatsApp is refused'

$l2 = New-WaLane 'b' "To: 91234567`nAttachment: workflow.png`n`nSee the picture."
[IO.File]::WriteAllBytes("$l2/prospects/example/workflow.png", [byte[]](137, 80, 78, 71))
$script:calls = @()
Send-OutreachWhatsApp $l2 K1 example "$l2/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += @{ Path = $p; Body = $b } } | Out-Null
Assert-Equal '/api/sendImage' $script:calls[0].Path 'an attachment goes as one image message'
Assert-Equal 'See the picture.' $script:calls[0].Body.caption 'the body is the caption'
Assert-Equal 'image/png' $script:calls[0].Body.file.mimetype 'the image type is set'

$l3 = New-WaLane 'c' "To: 91234567`n`nHi"
Assert-Equal 'unknown' (Send-OutreachWhatsApp $l3 K1 example "$l3/prospects/example/outbox/whatsapp.txt" -Caller { throw 'The request was canceled due to the configured HttpClient.Timeout of 60 seconds elapsing. timed out' }) 'a timeout is unknown'

# Two messages: whatsapp.txt (text), then whatsapp-2.txt (image and caption)
function New-TwoMessageLane([string]$Name, [string]$Second = "To: 91234567`nAttachment: workflow.png`n`nHow it would run.`n`nWould you like to know more?") {
    $l = New-WaLane $Name "To: 91234567`n`nHi, this is Test."
    Set-Content "$l/prospects/example/outbox/whatsapp-2.txt" $Second
    [IO.File]::WriteAllBytes("$l/prospects/example/workflow.png", [byte[]](137, 80, 78, 71))
    $l
}
$rec = { param($p, $b) $script:calls += @{ Path = $p; Body = $b } }

$t1 = New-TwoMessageLane 'two'
$script:calls = @()
$r = Send-OutreachWhatsApp $t1 K1 example "$t1/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0
Assert-Equal 'sent' $r 'both messages sent'
Assert-Equal 2 $script:calls.Count 'two messages go'
Assert-Equal '/api/sendText' $script:calls[0].Path 'message 1 is text'
Assert-Equal 'Hi, this is Test.' $script:calls[0].Body.text 'message 1 body exactly'
Assert-Equal '/api/sendImage' $script:calls[1].Path 'message 2 is the image'
Assert-Equal "How it would run.`n`nWould you like to know more?" $script:calls[1].Body.caption 'message 2 caption exactly'
Assert-Equal 4 @(Read-SendLog $t1 whatsapp).Count 'each message logs attempting and sent'
Assert-Equal 2 (Get-SentToday (Split-Path (Split-Path $t1 -Parent) -Parent)) 'both messages count toward the cap'
Assert-Throws { Send-OutreachWhatsApp $t1 K1 example "$t1/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0 } 'a prospect with both sent is refused'

$t2 = New-TwoMessageLane 'two-text' "To: 91234567`n`nHow it would run.`n`nWould you like to know more?"
$script:calls = @()
Send-OutreachWhatsApp $t2 K1 example "$t2/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0 | Out-Null
Assert-Equal '/api/sendText' $script:calls[1].Path 'message 2 without an image goes as text'

$t3 = New-TwoMessageLane 'two-fail2'
$script:calls = @()
$r = Send-OutreachWhatsApp $t3 K1 example "$t3/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += @{ Path = $p }; if ($p -eq '/api/sendImage') { throw 'refused' } } -PauseSeconds 0
Assert-Equal 'failed' $r 'a failed message 2 makes the prospect failed'
$script:calls = @()
$r = Send-OutreachWhatsApp $t3 K1 example "$t3/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0
Assert-Equal 'sent' $r 'the retry completes the prospect'
Assert-Equal 1 $script:calls.Count 'the retry sends message 2 only'
Assert-Equal '/api/sendImage' $script:calls[0].Path 'the retried message is the image'

$t4 = New-TwoMessageLane 'two-fail1'
$script:calls = @()
$r = Send-OutreachWhatsApp $t4 K1 example "$t4/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += @{ Path = $p }; throw 'refused' } -PauseSeconds 0
Assert-Equal 'failed' $r 'a failed message 1 makes the prospect failed'
Assert-Equal 1 $script:calls.Count 'message 2 is not tried after message 1 fails'

$t5 = New-TwoMessageLane 'two-unknown2'
$r = Send-OutreachWhatsApp $t5 K1 example "$t5/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) if ($p -eq '/api/sendImage') { throw [TimeoutException]::new('slow') } } -PauseSeconds 0
Assert-Equal 'unknown' $r 'a timed-out message 2 is unknown'
Assert-Equal 1 @(Get-OpenSends $t5).Count 'the unknown message 2 is open'
Complete-Send $t5 whatsapp K1 'sent' -File "$t5/prospects/example/outbox/whatsapp-2.txt" -Actor owner
Assert-Equal 0 @(Get-OpenSends $t5).Count 'resolving message 2 frees the channel'
Assert-Equal 'sent' (@(Read-SendLog $t5 whatsapp | Where-Object { (Split-Path $_.file -Leaf) -eq 'whatsapp.txt' })[-1].result) 'message 1 keeps its own result'

$t6 = New-TwoMessageLane 'two-noimage' "To: 91234567`nAttachment: missing.png`n`nCaption"
$script:calls = @()
Assert-Throws { Send-OutreachWhatsApp $t6 K1 example "$t6/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0 } 'a missing image for message 2 refuses the prospect'
Assert-Equal 0 $script:calls.Count 'nothing goes when message 2 cannot'
Assert-Equal 0 @(Read-SendLog $t6 whatsapp).Count 'and nothing is logged'

$capWs = New-TestLane
$t7 = Join-Path $capWs 'lanes/cap'; New-Item -ItemType Directory "$t7/prospects/example/outbox" -Force | Out-Null
Set-Content "$t7/lane.md" "reply_owner: Test Owner"; Set-Content "$t7/prospects/example/contacts.md" "- Mobile: +65 9123 4567"
Add-TestCompany $t7 @{ key = 'K1'; name = 'EXAMPLE'; hook_arm = 'A' }
Set-Content "$t7/prospects/example/outbox/whatsapp.txt" "To: 91234567`n`nHi"; Set-Content "$t7/prospects/example/outbox/whatsapp-2.txt" "To: 91234567`n`nMore?"
$other = Join-Path $capWs 'lanes/other'; New-Item -ItemType Directory $other | Out-Null
$now = (Get-SgNow).ToString('s')
1..26 | ForEach-Object { [pscustomobject]@{ time = $now; key = "X$_"; folder = ''; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' } } | Export-Csv "$other/sends-email.csv" -NoTypeInformation
$script:calls = @()
Assert-Throws { Send-OutreachWhatsApp $t7 K1 example "$t7/prospects/example/outbox/whatsapp.txt" -Caller $rec -PauseSeconds 0 } 'with 26 sent, a two-message prospect is refused'
Assert-Equal 0 $script:calls.Count 'and message 1 does not go alone'

# Three messages: sent in order; discovery stops at the first gap; a failed message 3 is retried alone
$t8 = New-TwoMessageLane 'three' "To: 91234567`n`nTwo"
Set-Content "$t8/prospects/example/outbox/whatsapp-3.txt" "To: 91234567`n`nThree"
Set-Content "$t8/prospects/example/outbox/whatsapp-5.txt" "To: 91234567`n`nAfter a gap"
Assert-Equal 3 @(Get-WhatsAppMessages "$t8/prospects/example/outbox/whatsapp.txt").Count 'three messages are found, none after the gap'
$script:calls = @()
$r = Send-OutreachWhatsApp $t8 K1 example "$t8/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += $b.text; if ($b.text -eq 'Three') { throw 'refused' } } -PauseSeconds 0
Assert-Equal 'failed' $r 'a failed message 3 makes the prospect failed'
Assert-Equal 'Hi, this is Test.,Two,Three' ($script:calls -join ',') 'the three messages go in order'
$script:calls = @()
Assert-Equal 'sent' (Send-OutreachWhatsApp $t8 K1 example "$t8/prospects/example/outbox/whatsapp.txt" -Caller { param($p, $b) $script:calls += $b.text } -PauseSeconds 0) 'the retry completes the prospect'
Assert-Equal 'Three' ($script:calls -join ',') 'the retry sends message 3 only'
Assert-Equal 3 (Get-SentToday (Split-Path (Split-Path $t8 -Parent) -Parent)) 'a retried message counts once toward the cap'

# Check before settling or retrying: the gateway's own history decides
$nowEpoch = [DateTimeOffset]::new((Get-SgNow), [TimeSpan]::FromHours(8)).ToUnixTimeSeconds()
$mine = { param($text, $at = $nowEpoch) @{ fromMe = $true; body = $text; timestamp = $at; ack = 1 } }
$vo = New-WaLane 'verify' "To: 91234567`n`nHi, a quick idea."
$vf = "$vo/prospects/example/outbox/whatsapp.txt"
$since = (Get-SgNow).AddMinutes(-1)
$script:path = ''
Assert-Equal 'sent' (Test-WahaSentMessage $vf $since { param($p, $q) $script:path = $p; @(& $mine 'Hi, a  quick idea.') }) 'our message in the history is sent, whitespace aside'
Assert-Equal '/api/test-session/chats/6591234567@c.us/messages' $script:path 'the chat history is read for the recipient'
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since { @(@{ fromMe = $false; body = 'Hi, a quick idea.'; timestamp = $nowEpoch }) }) 'a reply is not our message, so it is missing'
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since { @(& $mine 'Hi, a quick idea.' ($nowEpoch - 3600)) }) 'an older identical message is not this send'
Assert-Equal $null (Test-WahaSentMessage $vf $since { @() }) 'an empty history cannot tell'
$quiet = { param($p, $q) if ($p -like '*/overview') { @{ lastMessage = @{ timestamp = $nowEpoch } } } else { @() } }
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since.AddMinutes(-15) $quiet) 'an empty history is missing once the gateway lists a message ten minutes later'
Assert-Equal $null (Test-WahaSentMessage $vf $since $quiet) 'a later message too soon after the attempt cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { throw 'gateway down' }) 'an unreadable gateway cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { @(@{ fromMe = $true; body = ""; timestamp = $nowEpoch }) }) 'a message of ours with no readable text cannot tell'
$vi = New-WaLane 'verify-img' "To: 91234567`nAttachment: workflow.png`n`nSee the picture."
Assert-Equal 'sent' (Test-WahaSentMessage "$vi/prospects/example/outbox/whatsapp.txt" $since { @(@{ fromMe = $true; body = ""; caption = 'See the picture.'; timestamp = $nowEpoch; ack = 1 }) }) 'an image is matched by its caption'

$timeout = { throw [TimeoutException]::new('The request timed out') }
$v1 = New-WaLane 'v-sent' "To: 91234567`n`nHi, a quick idea."
Assert-Equal 'sent' (Send-OutreachWhatsApp $v1 K1 example "$v1/prospects/example/outbox/whatsapp.txt" -Caller $timeout -VerifyCaller { @(& $mine 'Hi, a quick idea.') }) 'a timeout the gateway shows delivered is sent'
Assert-Equal 0 @(Get-OpenSends $v1).Count 'and nothing is left open'
$v2 = New-WaLane 'v-missing' "To: 91234567`n`nHi, a quick idea."
Assert-Equal 'failed' (Send-OutreachWhatsApp $v2 K1 example "$v2/prospects/example/outbox/whatsapp.txt" -Caller $timeout -VerifyCaller { @(& $mine 'Something else') }) 'a timeout with nothing at the gateway is failed'
$v3 = New-WaLane 'v-blind' "To: 91234567`n`nHi, a quick idea."
Assert-Equal 'unknown' (Send-OutreachWhatsApp $v3 K1 example "$v3/prospects/example/outbox/whatsapp.txt" -Caller $timeout -VerifyCaller { throw 'gateway down' }) 'a timeout the gateway cannot settle stays unknown'

# A retry asks again before it sends, and never sends what is already there
$v4 = New-WaLane 'v-retry' "To: 91234567`n`nHi, a quick idea."
$f4 = "$v4/prospects/example/outbox/whatsapp.txt"
Send-OutreachWhatsApp $v4 K1 example $f4 -Caller { throw 'Connection dropped' } -VerifyCaller { @(& $mine 'Something else') } | Out-Null
$script:calls = @()
Assert-Equal 'sent' (Send-OutreachWhatsApp $v4 K1 example $f4 -Caller $rec -VerifyCaller { @(& $mine 'Hi, a quick idea.') }) 'a retry finds the message already delivered'
Assert-Equal 0 $script:calls.Count 'and sends nothing'
$v5 = New-WaLane 'v-retry2' "To: 91234567`n`nHi, a quick idea."
$f5 = "$v5/prospects/example/outbox/whatsapp.txt"
Send-OutreachWhatsApp $v5 K1 example $f5 -Caller { throw 'Connection dropped' } -VerifyCaller { @(& $mine 'Something else') } | Out-Null
$script:calls = @()
Assert-Equal 'sent' (Send-OutreachWhatsApp $v5 K1 example $f5 -Caller $rec -VerifyCaller { @(& $mine 'Something else') }) 'a retry with nothing at the gateway sends'
Assert-Equal 1 $script:calls.Count 'one message goes'
$v6 = New-WaLane 'v-retry3' "To: 91234567`n`nHi, a quick idea."
$f6 = "$v6/prospects/example/outbox/whatsapp.txt"
Send-OutreachWhatsApp $v6 K1 example $f6 -Caller { throw 'Connection dropped' } -VerifyCaller { @(& $mine 'Something else') } | Out-Null
$script:calls = @()
Assert-Equal 'unknown' (Send-OutreachWhatsApp $v6 K1 example $f6 -Caller $rec -VerifyCaller { throw 'gateway down' }) 'a retry the gateway cannot check stops as unknown'
Assert-Equal 0 $script:calls.Count 'and sends nothing'
Assert-Equal 1 @(Get-OpenSends $v6).Count 'and the channel stops'
$v7 = New-WaLane 'v-retry4' "To: 91234567`n`nHi, a quick idea."
$f7 = "$v7/prospects/example/outbox/whatsapp.txt"
Send-OutreachWhatsApp $v7 K1 example $f7 -Caller $timeout -VerifyCaller { @(& $mine 'Something else') } | Out-Null
$script:calls = @()
Assert-Equal 'unknown' (Send-OutreachWhatsApp $v7 K1 example $f7 -Caller $rec -VerifyCaller { @() }) 'a failed timeout is not retried when the retry check cannot tell'
Assert-Equal 0 $script:calls.Count 'and nothing is sent'
$ack = { param($n) @(@{ fromMe = $true; body = 'Hi, a quick idea.'; timestamp = $nowEpoch; ack = $n }) }
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since { & $ack -1 }) 'a message that errored did not go'
Assert-Equal $null (Test-WahaSentMessage $vf $since { & $ack 0 }) 'a pending message cannot tell'
Assert-Equal 'sent' (Test-WahaSentMessage $vf $since { & $ack 1 }) 'an acknowledged message went'
Assert-Equal 'sent' (Test-WahaSentMessage $vf $since { ,@((& $ack 1), (& $mine 'Something else')) }) 'a reply that arrives as one nested array is read'
Assert-Equal $null (Test-WahaSentMessage $vf $since { $null }) 'an empty reply cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { '' }) 'a blank reply cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { @(@{ fromMe = $true; body = 'Hi, a quick idea.'; timestamp = $nowEpoch }) }) 'a message with no ack cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { 1..20 | ForEach-Object { & $mine "other $_" ($nowEpoch + $_) } }) 'a full window newer than the attempt cannot tell'
Assert-Equal $null (Test-WahaSentMessage $vf $since { @(@{ fromMe = $false; body = 'x' }) + (1..19 | ForEach-Object { & $mine "other $_" ($nowEpoch + $_) }) }) 'a message with no timestamp cannot tell'
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since { 1..19 | ForEach-Object { & $mine "other $_" ($nowEpoch + $_) } }) 'a window that is not full is readable'
Assert-Equal 'missing' (Test-WahaSentMessage $vf $since { @(& $mine 'old' ($nowEpoch - 3600)) + (1..19 | ForEach-Object { & $mine "other $_" ($nowEpoch + $_) }) }) 'a full window that reaches back before the attempt is readable'

Complete-Test
