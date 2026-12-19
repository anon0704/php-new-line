# Tests for the hourly send report (scripts/outreach-send/SendNotice.psm1), on invented data only. Every post goes to a test caller; nothing reaches a gateway.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendNotice.psm1') -Force
Set-TestDailyCap 27
$env:OWNER_MOBILE = '91234567'
$group = '120363000000000000@g.us'
$key = 'UEN:T00TEST1A'; $folder = 'example-t00test1a'
$day = (Get-SgNow).Date

function New-NoticeLane([string]$Ws, [string]$Name, [string]$Notify, [string]$To = $group, [string]$Arm = 'A') {
    $lane = Join-Path $Ws "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/$folder" -Force | Out-Null
    Set-Content "$lane/lane.md" "# Lane`nreply_owner: Test Owner$(if ($Notify) { "`nnotify: $Notify" })$(if ($To) { "`nnotify_to: $To" })"
    $co = @{ key = $key; uen = 'T00TEST1A'; name = 'EXAMPLE PTE. LTD.' }; if ($Arm) { $co.hook_arm = $Arm }
    Add-TestCompany $lane $co
    $lane
}
function Add-Log([string]$Lane, [string]$Channel, [string]$At, [string]$Result, [string]$To, [string]$File, [string]$Err) {
    foreach ($r in 'attempting', $Result) { [pscustomobject]@{ time = $day.Add([timespan]$At).ToString('s'); key = $key; folder = $folder; account = 'test'; recipient = $To; file = $(if ($File) { "$Lane/prospects/$folder/$File" }); hash = ''; result = $r; error = $(if ($r -eq $Result) { $Err }) } | Export-Csv "$Lane/sends-$Channel.csv" -Append -NoTypeInformation -Encoding utf8 }
}
$script:posts = @()
$capture = { param($p, $b) $script:posts += , @($p, $b) }
function Send-Report([string]$Ws, [string]$At, $Caller = $capture) { Send-HourlyReport -WorkspaceDir $Ws -Now $day.Add([timespan]$At) -Caller $Caller }

# Two lanes that share a chat give one message: a line per send in time order, then the day's total.
$ws = New-TestLane; $a = New-NoticeLane $ws 'lane-a' 'both'; $b = New-NoticeLane $ws 'lane-b' 'hourly' -Arm 'B+'
Add-Log $a email '08:33' 'sent' 'boss@example.com' 'email.txt'
Add-Log $b email '08:20' 'sent' 'two@example.com' 'email-2.txt'
Send-Report $ws '09:00'
Assert-Equal 1 $script:posts.Count 'one message an hour for lanes that share a chat'
Assert-True ($script:posts[0][0] -eq '/api/sendText' -and $script:posts[0][1].chatId -eq $group) 'to the lanes'' notify chat'
$lines = $script:posts[0][1].text -split "`n"
Assert-Equal '*Sends 08:00 to 09:00*' $lines[0] 'headed with the hour'
Assert-Equal 'lane-b · EXAMPLE PTE. LTD. · email 2 to two@example.com · 08:20 · arm B+' $lines[1] 'one line per send, earliest first'
Assert-Equal 'lane-a · EXAMPLE PTE. LTD. · email 1 to boss@example.com · 08:33 · arm A' $lines[2] 'in the agreed form'
Assert-Equal '*Sent 2/27 today*' $lines[-1] 'and the total once, at the end'
Send-Report $ws '10:00'
Assert-Equal 1 $script:posts.Count 'an hour with no sends posts nothing'

# A failed post carries its lines into the next hour; nothing is listed twice.
Add-Log $a email '10:10' 'sent' 'three@example.com' 'email.txt'
Assert-Throws { Send-Report $ws '11:00' { throw 'gateway down' } } 'a failed post is raised'
Add-Log $a email '11:10' 'sent' 'four@example.com' 'email-2.txt'
Send-Report $ws '12:00'
Assert-True ($script:posts[-1][1].text -match 'three@example' -and $script:posts[-1][1].text -match 'four@example' -and $script:posts[-1][1].text -notmatch 'boss@example') 'and its lines go with the next hour''s'

# A WhatsApp of three messages is one line; a retried failure is left out; a final one gives its reason.
$ws = New-TestLane; $a = New-NoticeLane $ws 'lane-w' 'both'
foreach ($n in 'whatsapp.txt', 'whatsapp-2.txt', 'whatsapp-3.txt') { Set-Content "$a/prospects/$folder/$n" "To: 91234567`n`nHi" }
Add-Log $a whatsapp '08:10' 'sent' '91234567' 'whatsapp.txt'; Add-Log $a whatsapp '08:11' 'sent' '91234567' 'whatsapp-2.txt'
$script:posts = @(); Send-Report $ws '08:30'
Assert-Equal 0 $script:posts.Count 'messages 1 and 2 give no line'
Add-Log $a whatsapp '08:31' 'sent' '91234567' 'whatsapp-3.txt'
Add-Log $a email '08:32' 'failed' 'boss@example.com' 'email.txt' ('x' * 100)
Add-Log $a portal '08:33' 'unknown' 'Portal' '' 'slow'
Send-Report $ws '09:00'
$text = $script:posts[0][1].text
Assert-True ($text -match '(?m)^lane-w · .* · whatsapp 1 to 91234567 · 08:31 · arm A$') 'message 3 gives the one line'
Assert-True ($text -match '(?m)^FAILED: .* · arm A · x{60}$') 'a failure says so, with its reason cut to 60 characters'
Assert-True ($text -match '(?m)^UNKNOWN: .* portal 1 .* timed out, may have gone$') 'an unknown send says it may have gone'
$ws = New-TestLane; $a = New-NoticeLane $ws 'lane-r' 'both'
Set-Content "$a/prospects/$folder/whatsapp.txt" "To: 91234567`n`nHi"
Add-Log $a whatsapp '10:00' 'failed' '91234567' 'whatsapp.txt' 'Connection dropped'
$script:posts = @(); Send-Report $ws '10:30'
Assert-Equal 0 $script:posts.Count 'a WhatsApp failure that will be retried is left out'

# Other modes get nothing; with no notify_to it goes to OWNER_MOBILE.
foreach ($mode in '', 'daily', 'off') {
    $ws = New-TestLane; $a = New-NoticeLane $ws 'lane-q' $mode; Add-Log $a email '08:33' 'sent' 'boss@example.com' 'email.txt'
    $script:posts = @(); Send-Report $ws '09:00'
    Assert-Equal 0 $script:posts.Count "notify '$mode' gets no report"
}
$ws = New-TestLane; $a = New-NoticeLane $ws 'lane-o' 'both' ''; Add-Log $a email '08:33' 'sent' 'boss@example.com' 'email.txt'
Send-Report $ws '09:00'
Assert-Equal '6591234567@c.us' $script:posts[0][1].chatId 'no notify_to: OWNER_MOBILE'

# A send posts nothing of its own, and one with no valid arm is refused before it goes; a portal answer is not.
foreach ($stale in '', 'B') {
    $nl = New-NoticeLane (New-TestLane) "lane-n$($stale.Length)" 'hourly' -Arm ''
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $nl $key $s -Actor engine }
    Set-Content "$nl/prospects/$folder/contacts.md" "- Mobile: 91234567`n- Email: boss@example.com"
    if ($stale) { $csv = (Get-LaneFiles $nl).Register; $rows = @(Import-Csv $csv); $rows[0].hook_arm = $stale; $rows | Export-Csv $csv -NoTypeInformation -Encoding utf8 }
    $script:went = 0
    $ef = "$nl/prospects/$folder/email.txt"; Set-Content $ef "To: boss@example.com`nSubject: Hello`nBody"
    $wf = "$nl/prospects/$folder/whatsapp.txt"; Set-Content $wf "To: 91234567`n`nHi"
    $err = try { Invoke-Send $nl email $key $folder 'boss@example.com' $ef -Sender { $script:went++ } | Out-Null; '' } catch { $_.Exception.Message }
    Assert-True ($err -match 'no hook arm') "an email with arm '$stale' is refused with the reason ($err)"
    Assert-Throws { Invoke-Send $nl whatsapp $key $folder '91234567' $wf -Sender { $script:went++ } } "a WhatsApp with arm '$stale' is refused"
    Assert-Throws { Start-Send $nl linkedin $key $folder 'boss@example.com' } "a LinkedIn item with arm '$stale' is refused"
    Assert-Equal 0 $script:went 'nothing went'
    Assert-Equal 0 @(Read-SendLog $nl email).Count 'no send-log row for the refused email'
    Assert-Equal 'pack-ready' (Get-Company $nl $key).status 'the prospect stays pack-ready'
    Start-Send $nl portal $key $folder 'boss@example.com'
    Assert-Equal 1 @(Read-SendLog $nl portal).Count 'a portal answer is not refused for want of an arm'
}

Complete-Test
