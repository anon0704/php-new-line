# Tests for scripts/outreach-send/Send-WhatsApp.psm1 with a mocked caller. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\SendLog.psm1') -Force
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$env:WAHA_SESSION = 'test-session'

function New-WaLane([string]$Name, [string]$Outbox) {
    $lane = Join-Path (New-TestLane) "lanes/$Name"
    New-Item -ItemType Directory -Path "$lane/prospects/example" -Force | Out-Null
    Set-Content "$lane/lane.md" "reply_owner: Test Owner"
    Set-Content "$lane/prospects/example/contacts.md" "- Mobile: +65 9123 4567"
    Add-Company $lane @{ key = 'K1'; name = 'EXAMPLE' }
    foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane 'K1' $s -Actor engine }
    New-Item -ItemType Directory "$lane/prospects/example/outbox" -Force | Out-Null
    Set-Content "$lane/prospects/example/outbox/whatsapp.txt" $Outbox
    $lane
}

Assert-Equal '6591234567@c.us' (ConvertTo-ChatId '9123 4567') 'a local mobile becomes a chat id'
Assert-Throws { ConvertTo-ChatId '6123 4567' } 'a landline is refused'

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

Complete-Test
