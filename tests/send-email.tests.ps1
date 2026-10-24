# Tests for scripts/outreach-send/Send-Email.psm1 with a mocked caller. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-Email.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$env:SENDER_EMAIL = 'sender@example.com'; $env:SENDER_NAME = 'Test Sender'

function New-EmailLane([string]$Name) {
    $lane = Join-Path (New-TestLane) "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/example" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    Set-Content "$lane/prospects/example/contacts.md" "- Email: boss@example.com"
    Add-Company $lane @{ key = 'K1'; name = 'EXAMPLE' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'K1' $s -Actor engine }
    Set-Content "$lane/prospects/example/email.txt" "To: boss@example.com`nSubject: A quicker month-end`n`nHello,`nBody text."
    $lane
}

$lane = New-EmailLane 'a'
$script:seen = $null
$r = Send-OutreachEmail $lane K1 example "$lane/prospects/example/email.txt" -Caller { param($m) $script:seen = @{ To = $m.To[0].Address; Subject = $m.Subject; Body = $m.Body; From = $m.From.Address } }
Assert-Equal 'sent' $r 'a send through the caller is sent'
Assert-Equal 'boss@example.com' $script:seen.To 'goes to the To: line'
Assert-Equal 'A quicker month-end' $script:seen.Subject 'uses the Subject: line'
Assert-Equal "Hello,`nBody text." $script:seen.Body 'sends the body exactly'
Assert-Equal 'sender@example.com' $script:seen.From 'from the sender mailbox'
Assert-Throws { Send-OutreachEmail $lane K1 example "$lane/prospects/example/email.txt" -Caller { } } 'a second send is refused'

$l2 = New-EmailLane 'b'
Assert-Equal 'failed' (Send-OutreachEmail $l2 K1 example "$l2/prospects/example/email.txt" -Caller { throw 'Mailbox unavailable' }) 'a refused send is failed'
$l3 = New-EmailLane 'c'
Assert-Equal 'unknown' (Send-OutreachEmail $l3 K1 example "$l3/prospects/example/email.txt" -Caller { throw [Net.Mail.SmtpException]::new('The operation has timed out.') }) 'an SMTP timeout is unknown'

$l4 = New-EmailLane 'd'
Set-Content "$l4/prospects/example/email.txt" "To: someone@else.com`nSubject: Hi`n`nBody"
Assert-Throws { Send-OutreachEmail $l4 K1 example "$l4/prospects/example/email.txt" -Caller { } } 'a recipient not in contacts.md is refused'
Assert-Equal 0 @(Read-SendLog $l4 email).Count 'a refused check writes no row'

Complete-Test
