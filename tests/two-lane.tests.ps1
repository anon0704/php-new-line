# U9: a Sales Navigator lane and a plain lane sharing one LinkedIn account, proved at script level on invented data.
# Every send goes through Invoke-Send with a stub sender; nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$send = Join-Path $PSScriptRoot '..\scripts\outreach-send'
$engine = Join-Path $PSScriptRoot '..\scripts\prospect-engine'
Import-Module (Join-Path $send 'SendLog.psm1') -Force
Import-Module (Join-Path $send 'MorningReport.psm1') -Force
Import-Module (Join-Path $send 'TimeoutPings.psm1') -Force
Import-Module (Join-Path $engine 'Register.psm1') -Force

$fence = '```'
$today = (Get-SgNow).Date
$day = $today.ToString('yyyy-MM-dd')
$window = "$($today.AddDays(-30).ToString('yyyy-MM-dd'))..$($today.AddDays(30).ToString('yyyy-MM-dd'))"

$ws = New-TestLane
New-Item -ItemType Directory -Path (Join-Path $ws 'rules') -Force | Out-Null
Set-Content (Join-Path $ws 'rules/sales-plan.md') -Encoding utf8 -Value @(
    '# Sales plan', '',
    '- LinkedIn: `linkedin_messages_day: 2` `linkedin_requests_day: 2` `linkedin_window: 00:00-23:59` `linkedin_gap_minutes: 0-0`')

function New-Lane([string]$Name, [string]$Tag, [string[]]$Extra, [string[]]$Block) {
    $lane = Join-Path $ws "lanes/$Name"; $folder = "$Name-prospect"; $key = "UEN:$Tag"
    New-Item -ItemType Directory -Path "$lane/prospects/$folder/outbox" -Force | Out-Null
    Set-Content "$lane/lane.md" -Encoding utf8 -Value (@("# $Name", '', 'reply_owner: Test Owner') + $Extra + @('', "${fence}prospect-collection", 'collector: test', 'sources: s=x', 'refresh_days: 30', 'daily_target: 5', 'meeting_target: 4', 'approved: 2026-11-10 test') + $Block + $fence)
    Set-Content "$lane/prospects/$folder/contacts.md" -Encoding utf8 -Value @("# Contacts: $Name", '', "- LinkedIn: https://www.linkedin.com/in/$Name-one", "- LinkedIn: https://www.linkedin.com/in/$Name-two", "- LinkedIn: https://www.linkedin.com/in/$Name-three")
    Add-TestCompany $lane @{ key = $key; name = "$Name PTE. LTD."; hook_arm = 'A' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $key $s -Actor engine }
    [pscustomobject]@{ Lane = $lane; Folder = $folder; Key = $key; Name = $Name }
}
function New-Item2($L, [string]$Leaf, [int]$Person) {
    $p = Join-Path $L.Lane "prospects/$($L.Folder)/outbox/$Leaf"
    $to = "https://www.linkedin.com/in/$($L.Name)-" + @('', 'one', 'two', 'three')[$Person]
    Set-Content $p -Encoding utf8 -Value @("To: $to", '', 'Hello, a short invented message.')
    [pscustomobject]@{ folder = $L.Folder; file = "outbox/$Leaf"; channel = 'linkedin'; Path = $p; To = $to }
}
function Send-Item($L, $I, [scriptblock]$Sender = { 'credits-left: 49' }) {
    Invoke-Send $L.Lane linkedin $L.Key $L.Folder $I.To $I.Path -Sender $Sender
}
function Why($L, $I) { Test-Sendable $L.Lane linkedin $L.Key $L.Folder $I.To $I.Path }

$A = New-Lane 'lane-a' 'T0A' @('notify: off', 'sales_navigator: yes', 'linkedin_roles: owner, finance director', "reminder: $day Renew Sales Navigator.") @('inmail_allowance: 50', "subscription_window: $window", 'deadline: 2026-12-31')
$B = New-Lane 'lane-b' 'T0B' @() @('deadline: 2026-12-31')

$a1 = New-Item2 $A 'linkedin-inmail-1.txt' 1
$a2 = New-Item2 $A 'linkedin-open-2.txt' 2
$a3 = New-Item2 $A 'linkedin-note-3.txt' 3
$b1 = New-Item2 $B 'linkedin-note-1.txt' 1
Approve-TestItems $A.Lane @($a1, $a2, $a3)
Approve-TestItems $B.Lane @($b1)

$s = Get-LinkedInSettings $ws
Assert-True ($s.MessagesDay -eq 2 -and $s.RequestsDay -eq 2 -and $s.WindowStart -eq '00:00' -and $s.GapMinutes -eq 0) 'sales-plan.md settings are read'

# Lane A: each item is its own send; a second InMail to the prospect is refused (checked while a message is still free)
Assert-Equal 'sent' (Send-Item $A $a1) 'lane A InMail sent'
$a4 = New-Item2 $A 'linkedin-inmail-4.txt' 2
Assert-True ((Why $A $a4) -match 'already has an InMail') 'a second InMail to lane A prospect is refused'
Assert-Equal 'sent' (Send-Item $A $a2) 'lane A Open Profile message sent'

# A timeout in lane A leaves an unknown that stops LinkedIn in lane B too
Assert-Equal 'unknown' (Send-Item $A $a3 { throw [TimeoutException]::new('Sales Navigator timed out') }) 'a timeout in lane A is unknown'
Assert-Equal 1 @(Get-OpenSends $A.Lane linkedin).Count 'lane A has one open LinkedIn send'
Assert-True ((Why $B $b1) -match 'stopped until an unknown send in lane lane-a') 'lane B LinkedIn is blocked by lane A unknown'
Complete-Send $A.Lane linkedin $A.Key sent -Actor owner -File $a3.Path
Assert-Equal 0 @(Get-OpenSends $A.Lane linkedin).Count 'resolving frees lane A'
Assert-Equal '' (Why $B $b1) 'resolving also frees lane B'

# Shared request cap: lane A's note and lane B's note are two requests; a third in either lane is refused
Assert-Equal 'sent' (Send-Item $B $b1) 'lane B note sent as the second request'
$a5 = New-Item2 $A 'linkedin-note-5.txt' 1
$b2 = New-Item2 $B 'linkedin-note-2.txt' 2
Assert-True ((Why $A $a5) -match 'requests limit of 2 a day') 'a third request in lane A is refused'
Assert-True ((Why $B $b2) -match 'requests limit of 2 a day') 'a third request in lane B is refused'

# Per-item logging
$rowsA = Read-SendLog $A.Lane linkedin
$sentA = @($rowsA | Where-Object result -EQ 'sent' | ForEach-Object { Split-Path $_.file -Leaf } | Sort-Object)
Assert-Equal 'linkedin-inmail-1.txt,linkedin-note-3.txt,linkedin-open-2.txt' ($sentA -join ',') 'lane A three items each log as separate sends'
Assert-Equal 3 @($rowsA | Where-Object result -EQ 'attempting').Count 'one attempt per lane A item; the refused InMail left no row'
Assert-Equal 1 @(Read-SendLog $B.Lane linkedin | Where-Object result -EQ 'sent').Count 'lane B has one LinkedIn send'
Assert-Equal 'sent' (Get-Company $A.Lane $A.Key).status 'lane A prospect moved to sent'

# Control log
$ctlA = & (Join-Path $engine 'Show-ControlLog.ps1') -LaneDir $A.Lane -Today $today
$ctlB = & (Join-Path $engine 'Show-ControlLog.ps1') -LaneDir $B.Lane -Today $today
Assert-True ((Get-Content (Join-Path $A.Lane 'control-log.md') -Raw) -match 'InMail credits used: 1 of 50') 'lane A control log: InMail credits used: 1 of 50'
Assert-True ((Get-Content (Join-Path $B.Lane 'control-log.md') -Raw) -notmatch 'InMail') 'lane B control log has no renewal line'
Assert-True ($null -eq $ctlB.Renewal) 'lane B has no renewal figures'

# Morning report the next day. Lane A has notify: off, so only lane B's rows are in the report.
Set-LastRun -WorkspaceDir $ws -Now $today.AddHours(20)
$next = $today.AddDays(1).AddHours(8.5)
$rep = Get-MorningReport -WorkspaceDir $ws -Now $next
Assert-True ($rep -match 'LinkedIn sent: 1\b') "report shows LinkedIn sent for the notifying lane ($rep)"
Assert-True ($rep -match 'LinkedIn credits left: 49') 'report shows credits left 49'
Set-Content (Join-Path $A.Lane 'lane.md') -Encoding utf8 -Value ((Get-Content (Join-Path $A.Lane 'lane.md')) -replace '^notify: off', 'notify: daily')
$rep2 = Get-MorningReport -WorkspaceDir $ws -Now $next
Assert-True ($rep2 -match 'LinkedIn sent: 4\b') "with lane A notifying the report counts all four LinkedIn sends ($rep2)"
Assert-True ($rep2 -match 'LinkedIn credits left: 49') 'credits left 49 with both lanes in the report'

# Reminder: lane A's once, nothing for lane B
$script:msgs = @()
$catch = { param($t) $script:msgs += $t }
Send-TimeoutPings $ws -Now $today.AddHours(10) -Caller $catch | Out-Null
Assert-Equal 1 $script:msgs.Count 'one ping: lane A reminder'
Assert-Equal 'Renew Sales Navigator.' $script:msgs[0] 'the reminder text is sent'
Assert-True (Test-Path (Join-Path $ws "reminder-sent-lane-a-$day")) 'lane A reminder is stamped'
Assert-True (-not (Get-ChildItem $ws -Filter 'reminder-sent-lane-b*')) 'no reminder stamp for lane B'
Send-TimeoutPings $ws -Now $today.AddHours(11) -Caller $catch | Out-Null
Assert-Equal 1 $script:msgs.Count 'the reminder is not sent twice'

Remove-Item -Recurse -Force $ws
Complete-Test
