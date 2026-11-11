# Tests for the per-send notice (scripts/outreach-send/SendNotice.psm1, fired from Complete-Send), on invented data only.
# Every notice goes to a test caller; nothing reaches a gateway.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$env:OWNER_MOBILE = '91234567'
$key = 'UEN:T00TEST1A'; $folder = 'example-t00test1a'

function New-NoticeLane([string]$Ws, [string]$Name, [string]$Notify) {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/$folder" -Force | Out-Null
    $md = "# Lane`nreply_owner: Test Owner"
    if ($Notify) { $md += "`nnotify: $Notify" }
    Set-Content "$lane/lane.md" -Value $md
    Set-Content "$lane/prospects/$folder/contacts.md" -Value "- Mobile: 91234567`n- Email: boss@example.com"
    Add-Company $lane @{ key = $key; uen = 'T00TEST1A'; name = 'EXAMPLE PTE. LTD.' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $key $s -Actor engine }
    $lane
}

$script:notices = @()
$capture = { param($p, $b) $script:notices += , @($p, $b) }
Set-NoticeCaller $capture

# AE1: a both lane, email sent
$ws = New-TestLane; $lane = New-NoticeLane $ws 'lane-a' 'both'
$out = Join-Path $lane "prospects/$folder/email.txt"
Set-Content $out "To: boss@example.com`nSubject: Hello`nBody"
Assert-Equal 'sent' (Invoke-Send $lane email $key $folder 'boss@example.com' $out -Sender { }) 'the send still returns sent'
Assert-Equal 1 $script:notices.Count 'one notice'
Assert-Equal '/api/sendText' $script:notices[0][0] 'sent as text'
Assert-Equal '6591234567@c.us' $script:notices[0][1].chatId 'goes to OWNER_MOBILE'
Assert-True ($script:notices[0][1].text -match '^Sent: lane-a · EXAMPLE PTE\. LTD\. · email 1 to boss@example\.com · \d\d:\d\d · 1 of 27 today$') "the line has the agreed form ($($script:notices[0][1].text))"
Assert-Equal 2 @(Read-SendLog $lane email).Count 'no extra send-log row'
Assert-Equal 1 (Get-SentToday $ws) 'the cap count is unchanged by the notice'
$gl = New-NoticeLane (New-TestLane) 'lane-g' 'both'
Add-Content (Join-Path $gl 'lane.md') "`nnotify_to: 120363000000000000@g.us"
$gout = Join-Path $gl "prospects/$folder/email.txt"
Set-Content $gout "To: boss@example.com`nSubject: Hello`nBody"
$script:notices = @()
Assert-Equal 'sent' (Invoke-Send $gl email $key $folder 'boss@example.com' $gout -Sender { }) 'a notify_to lane still sends'
Assert-Equal '120363000000000000@g.us' $script:notices[0][1].chatId 'notify_to: a group id goes to that group'

# Email 2, failed and unknown
$script:notices = @()
$out2 = Join-Path $lane "prospects/$folder/email-2.txt"
Set-Content $out2 "To: other@example.com`nSubject: Hello`nBody"
Add-Content "$lane/prospects/$folder/contacts.md" "`n- Email: other@example.com"
Invoke-Send $lane email $key $folder 'other@example.com' $out2 -Sender { throw 'refused' } | Out-Null
Assert-True ($script:notices[0][1].text -match '^Failed: .* · email 2 to other@example\.com') 'a failed email-2 says Failed and email 2'
$script:notices = @()
Invoke-Send $lane email $key $folder 'other@example.com' $out2 -Sender { throw [TimeoutException]::new('slow') } | Out-Null
Assert-True ($script:notices[0][1].text -match '^Unknown: ') 'an unknown send says Unknown'
$script:notices = @()
Complete-Send $lane email $key 'sent' -File $out2 -Actor owner
Assert-True ($script:notices[0][1].text -match '^Sent: ') 'an owner-resolved send notifies'

# AE3: portal and LinkedIn through Complete-Send directly, no cap part
$script:notices = @()
$pws = New-TestLane; $pl = New-NoticeLane $pws 'lane-p' 'per-send'
Start-Send $pl portal $key $folder 'boss@example.com'
Complete-Send $pl portal $key 'sent'
Assert-True ($script:notices[0][1].text -match '^Sent: lane-p · .* · portal 1 to boss@example\.com · \d\d:\d\d$') "a portal line has no cap part ($($script:notices[0][1].text))"
$script:notices = @()
Start-Send $pl linkedin $key $folder 'boss@example.com'
Complete-Send $pl linkedin $key 'sent'
Assert-True ($script:notices[0][1].text -match 'linkedin 1 to .* · \d\d:\d\d$') 'a LinkedIn line has no cap part'
$script:notices = @()
$fpl = New-NoticeLane (New-TestLane) 'lane-p2' 'per-send'
Start-Send $fpl portal $key $folder 'boss@example.com'
Complete-Send $fpl portal $key 'failed' -Message 'stopped at review'
Assert-True ($script:notices[0][1].text -match '^Failed: .* portal 1') 'a failed portal answer says Failed'

# AE2: no notify line, daily and off never call
foreach ($mode in '', 'daily', 'off') {
    $script:notices = @()
    $w = New-TestLane; $l = New-NoticeLane $w 'lane-q' $mode
    $f = Join-Path $l "prospects/$folder/email.txt"; Set-Content $f "To: boss@example.com`nSubject: Hello`nBody"
    Invoke-Send $l email $key $folder 'boss@example.com' $f -Sender { } | Out-Null
    Assert-Equal 0 $script:notices.Count "notify '$mode' sends no notice"
}

# A call never notifies
$script:notices = @()
Start-Send $pl call $key $folder 'boss@example.com'
Complete-Send $pl call $key 'sent'
Assert-Equal 0 $script:notices.Count 'a call gives no notice'

# A WhatsApp row of three messages gets one notice
$script:notices = @()
$ww = New-TestLane; $wl = New-NoticeLane $ww 'lane-w' 'per-send'
$dir = Join-Path $wl "prospects/$folder"
foreach ($n in 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt') { Set-Content (Join-Path $dir $n) "To: 91234567`n`nHi" }
$msgs = 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt' | ForEach-Object { Join-Path $dir $_ }
Invoke-Send $wl whatsapp $key $folder '91234567' $msgs[0] -Sender { } | Out-Null
Invoke-Send $wl whatsapp $key $folder '91234567' $msgs[1] -Sender { } | Out-Null
Assert-Equal 0 $script:notices.Count 'messages 1 and 2 give nothing'
Invoke-Send $wl whatsapp $key $folder '91234567' $msgs[2] -Sender { } | Out-Null
Assert-Equal 1 $script:notices.Count 'message 3 gives one notice'
Assert-True ($script:notices[0][1].text -match 'whatsapp 1 to 91234567 · \d\d:\d\d · 3 of 27 today$') 'contact 1 messages are pack item 1'
$script:notices = @()
$fw = New-TestLane; $fl = New-NoticeLane $fw 'lane-f' 'both'
$fd = Join-Path $fl "prospects/$folder"
foreach ($n in 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt') { Set-Content (Join-Path $fd $n) "To: 91234567`n`nHi" }
Invoke-Send $fl whatsapp $key $folder '91234567' (Join-Path $fd 'whatsapp.txt') -Sender { } | Out-Null
Invoke-Send $fl whatsapp $key $folder '91234567' (Join-Path $fd 'whatsapp-2.txt') -Sender { throw 'refused' } | Out-Null
Assert-Equal 1 $script:notices.Count 'a failure on message 2 gives one notice'
Assert-True ($script:notices[0][1].text -match '^Failed: ') 'and it says Failed'

# R5/R6: a failure or unknown line ends with its reason; a failure that will be retried sends nothing
$script:notices = @()
$rw2 = New-NoticeLane (New-TestLane) 'lane-r' 'both'
$rf = Join-Path $rw2 "prospects/$folder/email.txt"; Set-Content $rf "To: boss@example.com`nSubject: Hello`nBody"
Invoke-Send $rw2 email $key $folder 'boss@example.com' $rf -Sender { throw '(500) no LID found for 6591234567@s.whatsapp.net' } | Out-Null
Assert-True ($script:notices[0][1].text -match ' · not on WhatsApp$') 'no LID gives "not on WhatsApp"'
$script:notices = @()
Invoke-Send $rw2 email $key $folder 'boss@example.com' $rf -Sender { throw 'Connection dropped' } | Out-Null
Assert-True ($script:notices[0][1].text -match ' · gateway connection dropped$') 'a dropped connection is named'
$script:notices = @()
Invoke-Send $rw2 email $key $folder 'boss@example.com' $rf -Sender { throw ('x' * 100) } | Out-Null
Assert-True ($script:notices[0][1].text -match ' · x{60}$') 'other error text is cut to 60 characters'
$script:notices = @()
Invoke-Send $rw2 email $key $folder 'boss@example.com' $rf -Sender { throw [TimeoutException]::new('slow') } | Out-Null
Assert-True ($script:notices[0][1].text -match ' · timed out, may have gone$') 'an unknown send says it may have gone'
$script:notices = @()
$tw2 = New-NoticeLane (New-TestLane) 'lane-s' 'both'
$sf = Join-Path $tw2 "prospects/$folder/whatsapp.txt"; Set-Content $sf "To: 91234567`n`nHi"
Invoke-Send $tw2 whatsapp $key $folder '91234567' $sf -Sender { throw 'Connection dropped' } | Out-Null
Assert-Equal 0 $script:notices.Count 'a WhatsApp failure that will be retried sends no notice'
Invoke-Send $tw2 whatsapp $key $folder '91234567' $sf -Sender { } | Out-Null
Assert-True ($script:notices[0][1].text -match '^Sent: ') 'the retry that works sends the Sent line'
Assert-True ($script:notices[0][1].text -notmatch 'Connection') 'the Sent line has no reason'

# AE4: a throwing caller, and OWNER_MOBILE unset, never disturb the send
Set-NoticeCaller { throw 'gateway down' }
$tw = New-TestLane; $tl = New-NoticeLane $tw 'lane-t' 'both'
$tf = Join-Path $tl "prospects/$folder/email.txt"; Set-Content $tf "To: boss@example.com`nSubject: Hello`nBody"
Assert-Equal 'sent' (Invoke-Send $tl email $key $folder 'boss@example.com' $tf -Sender { }) 'a down gateway does not change the result'
Assert-Equal 'sent' (Read-SendLog $tl email)[-1].result 'the sent row is in the log'
Assert-Equal 'sent' (Read-Register $tl)[0].status 'the status move happened'
Set-NoticeCaller $capture
$script:notices = @()
$env:OWNER_MOBILE = ''
$uw = New-TestLane; $ul = New-NoticeLane $uw 'lane-u' 'both'
$uf = Join-Path $ul "prospects/$folder/email.txt"; Set-Content $uf "To: boss@example.com`nSubject: Hello`nBody"
Assert-Equal 'sent' (Invoke-Send $ul email $key $folder 'boss@example.com' $uf -Sender { }) 'an unset OWNER_MOBILE does not change the result'
$env:OWNER_MOBILE = '91234567'


# The hook-test arm: written by the script from the lane register only, shown only when the lane's test is on
function Send-ArmNotice([string]$Lane, [string]$Ws, [string]$Arm, [bool]$TestOn, [scriptblock]$Break) {
    $l = New-NoticeLane $Ws $Lane 'per-send'
    if ($TestOn) { Add-Content (Join-Path $l 'lane.md') "`nhook_test: on" }
    if ($Arm) { Update-Company $l $key @{ hook_arm = $Arm } }
    if ($Break) { & $Break $l }
    $f = Join-Path $l "prospects/$folder/email.txt"; Set-Content $f "To: boss@example.com`nSubject: Hello`nBody"
    $script:notices = @()
    Invoke-Send $l email $key $folder 'boss@example.com' $f -Sender { } | Out-Null
    [pscustomobject]@{ Lane = $l; Text = $script:notices[0][1].text }
}
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendNotice.psm1') -Force
$aw = New-TestLane
$r = Send-ArmNotice 'lane-aa' $aw 'A' $true
Assert-True ($r.Text -match '^Sent: lane-aa · .* · email 1 to boss@example\.com · \d\d:\d\d · 1 of \d+ today · arm A$') "arm A is appended ($($r.Text))"
$r = Send-ArmNotice 'lane-ab' (New-TestLane) 'B' $true
Assert-True ($r.Text -match ' of \d+ today · arm B$') 'arm B is appended'
$r = Send-ArmNotice 'lane-an' (New-TestLane) '' $true
Assert-True ($r.Text -match ' of \d+ today$') 'a prospect with no arm adds nothing'
$r = Send-ArmNotice 'lane-ao' (New-TestLane) 'B' $false
Assert-True ($r.Text -match ' of \d+ today$') 'a lane with the test off shows no arm'
$r = Send-ArmNotice 'lane-au' (New-TestLane) 'B' $true
$reg = (Get-LaneFiles $r.Lane).Register
[IO.File]::Delete($reg); [IO.Directory]::CreateDirectory($reg) | Out-Null
$script:notices = @()
Send-SendNotice -LaneDir $r.Lane -Channel email -Key $key -Result sent -Last @{ file = 'email.txt'; recipient = 'boss@example.com' } -Caller $capture
Assert-Equal 1 $script:notices.Count 'an unreadable register still sends the notice'
Assert-True ($script:notices[0][1].text -match '^Sent: .* of \d+ today$') "and it has no arm ($($script:notices[0][1].text))"
$r = Send-ArmNotice 'lane-ad' (New-TestLane) 'A' $true
Assert-True ($r.Text -match 'arm A$') 'derived from the register: arm A'
$r2 = Send-ArmNotice 'lane-ad2' (New-TestLane) 'B' $true
Assert-True ($r2.Text -match 'arm B$' -and $r2.Text -notmatch 'arm A') 'change the register arm and the line changes'
$cmd = Get-Command Send-SendNotice
Assert-True (-not ($cmd.Parameters.Keys | Where-Object { $_ -match 'arm' })) 'no parameter lets a caller pass the arm'

# The default route uses a short gateway timeout; real sends keep 60 s
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendNotice.psm1') -Force
$env:WAHA_URL = 'http://gateway.test'; $env:WAHA_SESSION = 's'; $env:WAHA_API_KEY = 'k'
$global:gwTimeouts = @()
function global:Invoke-RestMethod { param($Method, $Uri, $TimeoutSec, $Headers, $ContentType, $Body) $global:gwTimeouts += $TimeoutSec }
$dw = New-TestLane; $dl = New-NoticeLane $dw 'lane-d' 'both'
Send-SendNotice -LaneDir $dl -Channel email -Key $key -Result sent -Last @{ file = 'email.txt'; recipient = 'boss@example.com' }
Assert-Equal 10 $global:gwTimeouts[0] 'the notice default route times out at 10 s'
Invoke-Waha '/x' @{}
Assert-Equal 60 $global:gwTimeouts[-1] 'a real send keeps the 60 s timeout'

Complete-Test
