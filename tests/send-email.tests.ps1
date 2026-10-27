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
$r = Send-OutreachEmail $lane K1 example "$lane/prospects/example/email.txt" -Caller { param($m) $script:seen = $m } -SentCaller { param($mime) $script:copy = $mime }
Assert-Equal 'sent' $r 'a send through the caller is sent'
Assert-Equal 'boss@example.com' $script:seen.To 'goes to the To: line'
Assert-Equal 'A quicker month-end' $script:seen.Subject 'uses the Subject: line'
Assert-Equal "Hello,`nBody text." $script:seen.Body 'sends the body exactly'
Assert-Equal 'sender@example.com' $script:seen.From 'from the sender mailbox'
Assert-Equal 'Test Sender' $script:seen.FromName 'with the sender name'
Assert-Equal $script:seen.Mime $script:copy 'the exact message is copied to Sent after the send'
Assert-Equal 'eio@php-cpa.com.sg' ($script:seen.Cc -join ',') 'every email is CC''d to eio@php-cpa.com.sg by default'
Assert-True ($script:seen.Mime -match "(?m)^Cc: <eio@php-cpa\.com\.sg>\r$") 'the message has a Cc header'
$env:SENDER_CC = 'a@example.com, b@example.com'
$lc = New-EmailLane 'cc'
Send-OutreachEmail $lc K1 example "$lc/prospects/example/email.txt" -Caller { param($m) $script:seen = $m } | Out-Null
Assert-Equal 'a@example.com,b@example.com' ($script:seen.Cc -join ',') 'SENDER_CC overrides the default and takes several addresses'
Assert-True ($script:seen.Mime -match "(?m)^Cc: <a@example\.com>, <b@example\.com>\r$") 'several CCs share one Cc header'
Remove-Item Env:SENDER_CC
Assert-Equal '' (Read-SendLog $lane email)[-1].error 'a good copy logs no warning'
Assert-Throws { Send-OutreachEmail $lane K1 example "$lane/prospects/example/email.txt" -Caller { } } 'a second send is refused'

$l2 = New-EmailLane 'b'
Assert-Equal 'failed' (Send-OutreachEmail $l2 K1 example "$l2/prospects/example/email.txt" -Caller { throw 'Mailbox unavailable' }) 'a refused send is failed'
$l3 = New-EmailLane 'c'
Assert-Equal 'unknown' (Send-OutreachEmail $l3 K1 example "$l3/prospects/example/email.txt" -Caller { throw [TimeoutException]::new('The mail server timed out.') }) 'a timeout is unknown'

$l5 = New-EmailLane 'e'
Assert-Equal 'sent' (Send-OutreachEmail $l5 K1 example "$l5/prospects/example/email.txt" -Caller { } -SentCaller { throw 'No such folder' }) 'a failed copy keeps the send sent'
Assert-Equal 'sent; sent-copy failed: No such folder' (Read-SendLog $l5 email)[-1].error 'a failed copy is logged in the row'

$l6 = New-EmailLane 'f'
Send-OutreachEmail $l6 K1 example "$l6/prospects/example/email.txt" -Caller { } | Out-Null
Assert-Equal '' (Read-SendLog $l6 email)[-1].error 'a custom caller without -SentCaller saves no copy'

$l4 = New-EmailLane 'd'
Set-Content "$l4/prospects/example/email.txt" "To: someone@else.com`nSubject: Hi`n`nBody"
Assert-Throws { Send-OutreachEmail $l4 K1 example "$l4/prospects/example/email.txt" -Caller { } } 'a recipient not in contacts.md is refused'
Assert-Equal 0 @(Read-SendLog $l4 email).Count 'a refused check writes no row'

function Read-Part([string]$Text, [string]$Header) { [regex]::Match($Text, "(?m)^$Header`: (.*)`r$").Groups[1].Value }
function Read-B64([string]$Text) { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(($Text -replace '\s', ''))) }
$m = @{ From = 'sender@example.com'; FromName = 'Tést Sender'; To = 'boss@example.com'; Subject = 'Month-end — quicker'; Body = "Hello,`n.dot line`nBody"; Attachment = $null }
$mt = ConvertTo-MimeMessage $m
Assert-Equal "=?utf-8?B?$([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('Tést Sender')))?= <sender@example.com>" (Read-Part $mt 'From') 'MIME From has the display name'
Assert-Equal '<boss@example.com>' (Read-Part $mt 'To') 'MIME To'
Assert-Equal '' (Read-Part $mt 'Cc') 'no Cc header when there is no CC'
Assert-Equal 'Month-end — quicker' (Read-B64 ((Read-Part $mt 'Subject') -replace '^=\?utf-8\?B\?|\?=$')) 'MIME Subject round-trips'
Assert-True ((Read-Part $mt 'Date') -and (Read-Part $mt 'Message-ID') -and (Read-Part $mt 'MIME-Version') -eq '1.0') 'MIME has Date, Message-ID and MIME-Version'
Assert-Equal "Hello,`n.dot line`nBody" (Read-B64 ($mt -split "`r`n`r`n", 2)[1]) 'MIME body round-trips'
$dir = New-TestLane
$pdf = Join-Path $dir 'card.pdf'; [IO.File]::WriteAllBytes($pdf, [byte[]](1..200))
$m.Attachment = $pdf
$mt = ConvertTo-MimeMessage $m
$b = [regex]::Match($mt, 'boundary="([^"]+)"').Groups[1].Value
$parts = $mt -split "--$b"
Assert-True ($mt -match 'multipart/mixed' -and $parts.Count -eq 4) 'a PDF is multipart/mixed with two parts'
Assert-Equal "Hello,`n.dot line`nBody" (Read-B64 ($parts[1] -split "`r`n`r`n", 2)[1]) 'multipart body round-trips'
Assert-True ($parts[2] -match 'application/octet-stream; name="card.pdf"' -and $parts[2] -match 'Content-Disposition: attachment; filename="card.pdf"') 'a PDF stays an attachment'
Assert-Equal ([Convert]::ToBase64String([byte[]](1..200))) ((($parts[2] -split "`r`n`r`n", 2)[1]) -replace '\s', '') 'attachment bytes round-trip'

$img = Join-Path $dir 'card.png'; [IO.File]::WriteAllBytes($img, [byte[]](1..200))
$m.Attachment = $img; $m.Body = "Hi <Boss> & 'team' `"x`",`ncafé — soon"
$mt = ConvertTo-MimeMessage $m
$b = [regex]::Match($mt, 'multipart/related; boundary="([^"]+)"').Groups[1].Value
$a = [regex]::Match($mt, 'multipart/alternative; boundary="([^"]+)"').Groups[1].Value
$parts = $mt -split "--$b"
$alt = $parts[1] -split "--$a"
Assert-True ($b -and $a -and $parts.Count -eq 4 -and $alt.Count -eq 4) 'an image is multipart/related holding an alternative and the image'
Assert-Equal $m.Body (Read-B64 ($alt[1] -split "`r`n`r`n", 2)[1]) 'the plain text part round-trips'
Assert-True ($alt[2] -match 'Content-Type: text/html; charset=utf-8') 'the alternative has an HTML part'
$html = Read-B64 ($alt[2] -split "`r`n`r`n", 2)[1]
$cid = [regex]::Match($parts[2], '(?m)^Content-ID: <(.+)>\r$').Groups[1].Value
Assert-Equal "<html><body>Hi &lt;Boss&gt; &amp; &#39;team&#39; &quot;x&quot;,<br>`ncaf&#233; — soon<br>`n<img src=`"cid:$cid`" alt=`"`"></body></html>" $html 'the HTML is the escaped body then the image'
Assert-Equal $m.Body ([Net.WebUtility]::HtmlDecode(($html -replace '^<html><body>|<br>\n<img.*$' -replace '<br>\n', "`n"))) 'the HTML text decodes to the exact body'
Assert-True ($cid -and $parts[2] -match 'image/png; name="card.png"' -and $parts[2] -match 'Content-Disposition: inline; filename="card.png"') 'the image is inline with a Content-ID'
Assert-Equal ([Convert]::ToBase64String([byte[]](1..200))) ((($parts[2] -split "`r`n`r`n", 2)[1]) -replace '\s', '') 'image bytes round-trip'
Assert-True (-not ($mt -match '(?<!\r)\n')) 'every line ends in CRLF'
Complete-Test
