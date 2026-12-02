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
    Add-TestCompany $lane @{ key = 'K1'; name = 'EXAMPLE'; hook_arm = 'A' }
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

# --- Mailbox drafts (U3): the IMAP conversation is recorded and replayed by a mock -Caller ---
$dl = Join-Path (New-TestLane) 'prospects/example'
New-Item -ItemType Directory -Path "$dl/outbox" -Force | Out-Null
[IO.File]::WriteAllBytes("$dl/card.png", [byte[]](1..200))
$ob = "$dl/outbox/email.txt"
Set-Content $ob "To: boss@example.com`nSubject: A quicker month-end`nAttachment: card.png`n`nHello,`nBody text."
$script:calls = [Collections.Generic.List[hashtable]]::new()
$script:fetched = $null; $script:searchHits = ''; $script:atStore = $null
$imap = {
    param($cmd, $lit)
    $script:calls.Add(@{ Cmd = $cmd; Lit = $lit })
    if ($cmd -like 'UID SEARCH*') { return @{ Lines = @("* SEARCH $script:searchHits"); Literal = $null } }
    if ($cmd -like 'UID FETCH*') { return @{ Lines = @('* 1 FETCH (UID 7 BODY[] {1}', ')'); Literal = $script:fetched } }
    if ($cmd -like 'UID STORE*') { $script:atStore = Get-Content -LiteralPath $ob -Raw }
    @{ Lines = @(); Literal = $null }
}
$id = Save-EmailDraft -OutboxPath $ob -Caller $imap
Assert-True ($id -match '^[0-9a-f]{16,}$') 'a draft id is returned'
$app = @($script:calls | Where-Object { $_.Cmd -like 'APPEND*' })[0]
$script:searchHits = '7'; $script:calls.Clear()
Assert-Equal $id (Save-EmailDraft -OutboxPath $ob -Caller $imap) 'the same outbox file gives the same id'
Assert-Equal 0 @($script:calls | Where-Object { $_.Cmd -like 'APPEND*' }).Count 'a retried save finds the existing draft and appends nothing'
Assert-True ($app.Cmd -match '^APPEND "Drafts" \(\\Draft\) \{\d+\}$') 'APPEND goes to Drafts with the \Draft flag'
Assert-Equal ([int][regex]::Match($app.Cmd, '\{(\d+)\}').Groups[1].Value) ([Text.Encoding]::ASCII.GetByteCount($app.Lit)) 'the {N} count is the exact byte count of the message'
Assert-True ($app.Lit -match "(?m)^X-PHP-Outreach-Id: $id\r$") 'the message carries the X-PHP-Outreach-Id header'
Assert-True ($app.Lit -match 'multipart/related' -and $app.Lit -match '(?m)^To: <boss@example.com>\r$') 'the draft is the message the sender would send, image included'
Assert-True (-not ($app.Lit -match '(?<!\r)\n')) 'the draft uses CRLF only'

# The owner edits subject and body in the mailbox; the fetched message is the same shape with new text.
$edited = ConvertTo-MimeMessage @{ From = 'sender@example.com'; FromName = 'Test Sender'; To = 'boss@example.com'; Subject = 'A faster month-end — edited'; Body = "Hello Boss,`nEdited body.`nCafé line."; Attachment = "$dl/card.png"; OutreachId = $id }
$script:fetched = $edited; $script:calls.Clear()
$res = Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap
$o = Read-Outbox $ob
Assert-Equal 'A faster month-end — edited' $o.Subject 'the edited subject is copied back'
Assert-Equal "Hello Boss,`nEdited body.`nCafé line." $o.Body 'the edited body is copied back'
Assert-Equal 'boss@example.com' $o.To 'the recipient is copied back'
Assert-True ((Get-Content -LiteralPath $ob) -contains 'Attachment: card.png') 'the Attachment line is kept'
$cmds = @($script:calls.Cmd)
Assert-True ($cmds[0] -match '^SELECT "Drafts"$') 'it selects the Drafts folder'
Assert-True ($cmds[1] -eq "UID SEARCH HEADER X-PHP-Outreach-Id $id") 'it searches by the id header'
Assert-True ($cmds[2] -eq 'UID FETCH 7 (BODY.PEEK[])') 'it fetches without setting \Seen'
Assert-True ($cmds[3] -eq 'UID STORE 7 +FLAGS.SILENT (\Deleted)' -and $cmds[4] -eq 'UID EXPUNGE 7') 'it deletes the draft by UID last'
Assert-True ($script:atStore -match 'Edited body') 'the file is rewritten before the draft is deleted'
Assert-True ($res -match '^[0-9A-F]{12}$') 'the new 12-character content hash is returned'

# Quoted-printable text/plain, and a recipient edited in the mailbox.
$qp = "From: Test Sender <sender@example.com>`r`nTo: Other Person <other@example.com>`r`nSubject: =?utf-8?Q?Caf=C3=A9_plan?=`r`nMIME-Version: 1.0`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Transfer-Encoding: quoted-printable`r`n`r`nCaf=C3=A9 and a very long line that is soft wrapped =`r`nhere.`r`n"
$script:fetched = $qp
Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap | Out-Null
$o = Read-Outbox $ob
Assert-Equal 'other@example.com' $o.To 'an edited recipient is copied back'
Assert-Equal 'Café plan' $o.Subject 'a Q-encoded subject decodes'
Assert-Equal 'Café and a very long line that is soft wrapped here.' $o.Body 'quoted-printable text decodes with soft breaks joined'

# HTML-only message: text is the stripped HTML.
$script:fetched = "To: <boss@example.com>`r`nSubject: Html only`r`nContent-Type: text/html; charset=utf-8`r`n`r`n<html><body>Hi &amp; hello<br>`r`nline two</body></html>"
Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap | Out-Null
Assert-Equal "Hi & hello`nline two" (Read-Outbox $ob).Body 'an html-only draft is stripped to text'

# Zero or two matches change nothing and delete nothing.
Set-Content $ob "To: boss@example.com`nSubject: Keep me`n`nOriginal"
$before = Get-Content -LiteralPath $ob -Raw
$script:fetched = $edited; $script:calls.Clear(); $script:searchHits = ''
Assert-Throws { Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap } 'no matching draft throws'
Assert-Equal $before (Get-Content -LiteralPath $ob -Raw) 'no match leaves the outbox unchanged'
Assert-True (-not (@($script:calls.Cmd) -match 'FETCH|STORE|EXPUNGE')) 'no match fetches and deletes nothing'
$script:searchHits = '7 9'; $script:calls.Clear()
Assert-Throws { Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap } 'two matching drafts throw'
Assert-Equal $before (Get-Content -LiteralPath $ob -Raw) 'two matches leave the outbox unchanged'
Assert-True (-not (@($script:calls.Cmd) -match 'FETCH|STORE|EXPUNGE')) 'two matches fetch and delete nothing'

# An empty copied body throws before the file or the draft is touched.
$script:searchHits = '7'; $script:calls.Clear()
$script:fetched = "To: <boss@example.com>`r`nSubject: No text`r`nContent-Type: text/plain; charset=utf-8`r`n`r`n   `r`n"
Assert-Throws { Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap } 'an empty draft body throws'
Assert-Equal $before (Get-Content -LiteralPath $ob -Raw) 'an empty body leaves the outbox unchanged'
Assert-True (-not (@($script:calls.Cmd) -match 'STORE|EXPUNGE')) 'an empty body deletes no draft'

# Attachment: is read from the header lines only, not from the body.
Set-Content $ob "To: boss@example.com`nSubject: Body mentions it`n`nHello`nAttachment: fake.png"
$script:fetched = $edited
Copy-DraftToOutbox -OutboxPath $ob -Id $id -Caller $imap | Out-Null
Assert-True (-not ((Get-Content -LiteralPath $ob) -contains 'Attachment: fake.png')) 'an Attachment: line in the body is not kept as a header'

# The Sent folder tells whether an email left: 'sent' when listed, 'missing' when read and absent, nothing when it cannot be read.
$ws1 = New-TestLane
$sl = "$ws1/lanes/sentcheck"; New-Item -ItemType Directory -Path "$sl/prospects/p" -Force | Out-Null
Set-Content "$sl/prospects/p/email.txt" "To: p@example.com`nSubject: Hi`n`nBody"
$script:imap = @()
$filed = '28-Nov-2026 19:20:00 +0800'
$imapHit = { param($c) $script:imap += $c; if ($c -like 'UID SEARCH*') { @{ Lines = @('* SEARCH 4'); Literal = $null } } elseif ($c -like 'UID FETCH*') { @{ Lines = @("* 4 FETCH (UID 4 INTERNALDATE `"$filed`")"); Literal = $null } } else { @{ Lines = @(); Literal = $null } } }
$imapNone = { param($c) if ($c -like 'UID SEARCH*') { @{ Lines = @('* SEARCH'); Literal = $null } } else { @{ Lines = @(); Literal = $null } } }
$sinceE = [datetime]'2026-11-28T19:17:00'
Assert-Equal 'sent' (Test-EmailSentCopy "$sl/prospects/p/email.txt" $sinceE $imapHit) 'an email in the Sent folder is sent'
Assert-True ([bool]($script:imap -match 'SINCE 28-Nov-2026')) 'the search starts on the attempt day'
Assert-Equal 'missing' (Test-EmailSentCopy "$sl/prospects/p/email.txt" $sinceE $imapNone) 'one the folder does not list is missing'
Assert-Equal 'missing' (Test-EmailSentCopy "$sl/prospects/p/email.txt" ([datetime]'2026-11-28T19:30:00') $imapHit) 'a copy filed before the attempt is not this send'
Assert-True ([bool]($script:imap -match 'SUBJECT "Hi"')) 'a plain subject narrows the search'
$script:imap = @()
Set-Content "$sl/prospects/p/email-u.txt" "To: p@example.com`nSubject: Month-end — faster`n`nBody" -Encoding utf8
Assert-Equal 'sent' (Test-EmailSentCopy "$sl/prospects/p/email-u.txt" $sinceE $imapHit) 'a copy of an email with a non-ASCII subject is found by recipient and time'
Assert-True ([bool]($script:imap -notmatch 'SUBJECT')) 'and its subject is never searched'
Assert-Equal $null (Test-EmailSentCopy "$sl/prospects/p/email.txt" $sinceE { throw 'no route' }) 'an unreadable folder cannot tell'
Complete-Test
