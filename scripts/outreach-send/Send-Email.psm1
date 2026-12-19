# Sends one outbox email exactly as written, through SendLog's checks and log (U2).
# The default caller speaks SMTP itself: port 465 starts TLS at once, any other port uses STARTTLS.
# Tests pass their own -Caller so nothing reaches the network.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function ConvertTo-Base64Lines([byte[]]$Bytes) {
    [Convert]::ToBase64String($Bytes, [Base64FormattingOptions]::InsertLineBreaks)
}

function ConvertTo-EncodedWord([string]$Text) {
    '=?utf-8?B?' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Text)) + '?='
}

function ConvertTo-MimeMessage {
    # The full message text for DATA, from the hashtable Send-OutreachEmail builds.
    param([Parameter(Mandatory)][hashtable]$Message)
    $domain = ($Message.From -split '@')[-1]
    $head = @(
        "From: $(ConvertTo-EncodedWord $Message.FromName) <$($Message.From)>"
        "To: <$($Message.To)>"
        if ($Message.Cc) { "Cc: $((@($Message.Cc) | ForEach-Object { "<$_>" }) -join ', ')" }
        "Subject: $(ConvertTo-EncodedWord $Message.Subject)"
        "Date: $([DateTimeOffset]::Now.ToString('ddd, dd MMM yyyy HH:mm:ss zzz', [Globalization.CultureInfo]::InvariantCulture).Remove(29, 1))"
        "Message-ID: <$([guid]::NewGuid().ToString('N'))@$domain>"
        'MIME-Version: 1.0'
        if ($Message.OutreachId) { "X-PHP-Outreach-Id: $($Message.OutreachId)" }
    )
    $text = @(
        'Content-Type: text/plain; charset=utf-8'
        'Content-Transfer-Encoding: base64'
        ''
        (ConvertTo-Base64Lines ([Text.Encoding]::UTF8.GetBytes($Message.Body)))
    )
    $lines = if ($Message.Invite) {
        $b = 'b' + [guid]::NewGuid().ToString('N')
        $head + @("Content-Type: multipart/alternative; boundary=`"$b`"", '', "--$b") + $text + @("--$b", 'Content-Type: text/calendar; charset=utf-8; method=REQUEST', 'Content-Transfer-Encoding: base64', '', (ConvertTo-Base64Lines ([Text.Encoding]::UTF8.GetBytes($Message.Invite))), "--$b--")
    } elseif (-not $Message.Attachment) { $head + $text } else {
        $b = 'b' + [guid]::NewGuid().ToString('N')
        $name = Split-Path $Message.Attachment -Leaf
        $type = switch ([IO.Path]::GetExtension($name).ToLower()) { '.png' { 'image/png' } { $_ -in '.jpg', '.jpeg' } { 'image/jpeg' } '.gif' { 'image/gif' } default { 'application/octet-stream' } }
        $inline = $type -like 'image/*'
        $cid = [guid]::NewGuid().ToString('N') + "@$domain"
        $file = @(
            "--$b"
            "Content-Type: $type; name=`"$name`""
            'Content-Transfer-Encoding: base64'
            if ($inline) { "Content-ID: <$cid>" }
            "Content-Disposition: $(if ($inline) { 'inline' } else { 'attachment' }); filename=`"$name`""
            ''
            (ConvertTo-Base64Lines ([IO.File]::ReadAllBytes($Message.Attachment)))
            "--$b--"
        )
        if ($inline) {
            # An image shows inline under the text; mail apps without HTML still get the plain text.
            $a = 'a' + [guid]::NewGuid().ToString('N')
            $html = '<html><body>' + ([Net.WebUtility]::HtmlEncode($Message.Body) -replace '\r?\n', "<br>`n") + "<br>`n<img src=`"cid:$cid`" alt=`"`"></body></html>"
            $head + @("Content-Type: multipart/related; boundary=`"$b`"; type=`"multipart/alternative`"", '', "--$b", "Content-Type: multipart/alternative; boundary=`"$a`"", '', "--$a") + $text + @(
                "--$a"
                'Content-Type: text/html; charset=utf-8'
                'Content-Transfer-Encoding: base64'
                ''
                (ConvertTo-Base64Lines ([Text.Encoding]::UTF8.GetBytes($html)))
                "--$a--"
            ) + $file
        } else {
            $head + @("Content-Type: multipart/mixed; boundary=`"$b`"", '', "--$b") + $text + $file
        }
    }
    (($lines -join "`r`n") -split "`r?`n") -join "`r`n"
}

function Send-SmtpMessage {
    param([Parameter(Mandatory)][hashtable]$Message)
    $smtpHost = Get-SendSetting SENDER_SMTP_HOST
    $port = [int](Get-SendSetting SENDER_SMTP_PORT)
    $tcp = [Net.Sockets.TcpClient]::new()
    try {
        if (-not $tcp.ConnectAsync($smtpHost, $port).Wait(60000)) { throw [TimeoutException]::new("No answer from $smtpHost`:$port.") }
        $stream = $tcp.GetStream()
        $stream.ReadTimeout = 60000; $stream.WriteTimeout = 60000
        $open = {
            param($s)
            $ssl = [Net.Security.SslStream]::new($s)
            $ssl.AuthenticateAsClient($smtpHost)
            $ssl
        }
        if ($port -eq 465) { $stream = & $open $stream }
        $state = @{ Reader = $null; Writer = $null }
        $bind = {
            $state.Reader = [IO.StreamReader]::new($stream, [Text.Encoding]::ASCII, $false, 4096, $true)
            $state.Writer = [IO.StreamWriter]::new($stream, [Text.Encoding]::ASCII, 4096, $true)
            $state.Writer.NewLine = "`r`n"; $state.Writer.AutoFlush = $true
        }
        $read = {
            param([int[]]$Ok)
            try {
                do { $line = $state.Reader.ReadLine(); if ($null -eq $line) { throw 'The mail server closed the connection.' } } while ($line -match '^\d{3}-')
            } catch [IO.IOException] { throw [TimeoutException]::new("The mail server timed out: $($_.Exception.Message)") }
            if ([int]$line.Substring(0, 3) -notin $Ok) { throw "Mail server refused: $line" }
        }
        $say = { param($cmd, [int[]]$Ok) $state.Writer.WriteLine($cmd); & $read $Ok }
        & $bind
        & $read 220
        & $say "EHLO $([Net.Dns]::GetHostName())" 250
        if ($port -ne 465) {
            & $say 'STARTTLS' 220
            $stream = & $open $stream
            & $bind
            & $say "EHLO $([Net.Dns]::GetHostName())" 250
        }
        & $say 'AUTH LOGIN' 334
        & $say ([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-SendSetting SENDER_SMTP_USER)))) 334
        & $say ([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes((Get-SendSetting SENDER_SMTP_PASSWORD)))) 235
        & $say "MAIL FROM:<$($Message.From)>" 250
        try { & $say "RCPT TO:<$($Message.To)>" 250, 251 } catch { if ("$_" -match 'refused: 5') { throw "Recipient refused: $_" }; throw }
        foreach ($rcpt in @($Message.Cc)) { if ($rcpt) { & $say "RCPT TO:<$rcpt>" 250, 251 } }
        & $say 'DATA' 354
        $body = $Message.Mime -split "`r`n" | ForEach-Object { if ($_.StartsWith('.')) { ".$_" } else { $_ } }
        $state.Writer.Write(($body -join "`r`n") + "`r`n.`r`n")
        # The whole message is with the server now: anything but an outright refusal leaves it unknown, never failed and sent again.
        try { & $read 250 } catch { if ("$_" -match 'Mail server refused') { throw }; throw [TimeoutException]::new("No clear answer after the message: $_") }
        try { $state.Writer.WriteLine('QUIT') } catch { }
    } finally { $tcp.Dispose() }
}

function Get-OptionalSetting([string]$Name, [string]$Default) {
    try { Get-SendSetting $Name } catch { $Default }
}

function Save-ImapSentCopy {
    # Appends the sent message to the mailbox's Sent folder over IMAP (implicit TLS, port 993).
    param([Parameter(Mandatory)][string]$Mime)
    $imapHost = Get-OptionalSetting SENDER_IMAP_HOST (Get-SendSetting SENDER_SMTP_HOST)
    $folder = Get-OptionalSetting SENDER_SENT_FOLDER 'Sent Items'
    $tcp = [Net.Sockets.TcpClient]::new()
    try {
        if (-not $tcp.ConnectAsync($imapHost, 993).Wait(60000)) { throw "No answer from $imapHost`:993." }
        $ssl = [Net.Security.SslStream]::new($tcp.GetStream())
        $ssl.ReadTimeout = 60000; $ssl.WriteTimeout = 60000
        $ssl.AuthenticateAsClient($imapHost)
        $reader = [IO.StreamReader]::new($ssl, [Text.Encoding]::ASCII, $false, 4096, $true)
        $writer = [IO.StreamWriter]::new($ssl, [Text.Encoding]::ASCII, 4096, $true)
        $writer.NewLine = "`r`n"; $writer.AutoFlush = $true
        $quote = { param($s) '"' + ($s -replace '(["\\])', '\$1') + '"' }
        $await = {
            param($Tag)
            do { $line = $reader.ReadLine(); if ($null -eq $line) { throw 'The mail server closed the connection.' } } while (-not $line.StartsWith("$Tag "))
            if ($line -notmatch "^$Tag OK") { throw "Mail server refused: $line" }
        }
        if ($reader.ReadLine() -notmatch '^\* OK') { throw 'The mail server did not greet.' }
        $writer.WriteLine("a1 LOGIN $(& $quote (Get-SendSetting SENDER_SMTP_USER)) $(& $quote (Get-SendSetting SENDER_SMTP_PASSWORD))"); & $await a1
        $writer.WriteLine("a2 APPEND $(& $quote $folder) (\Seen) {$([Text.Encoding]::ASCII.GetByteCount($Mime))}")
        $line = $reader.ReadLine(); if ($line -notmatch '^\+') { throw "Mail server refused: $line" }
        $writer.Write($Mime + "`r`n"); & $await a2
        try { $writer.WriteLine('a3 LOGOUT') } catch { }
    } finally { $tcp.Dispose() }
}

function Send-OutreachEmail {
    # Returns the result: sent, failed or unknown. Throws without sending when a check refuses it.
    # After a send, a copy goes to the Sent folder; a failed copy is logged in the row and the send stays sent.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$File,
        [scriptblock]$Caller = { param($m) Send-SmtpMessage $m },
        [scriptblock]$SentCaller
    )
    $o = Read-Outbox $File
    if (-not $o.Subject) { throw "No 'Subject:' line in $File." }
    $from = Get-SendSetting SENDER_EMAIL
    # Every email is copied to the CC list: SENDER_CC (comma-separated) or, when unset, the PHP engagement inbox.
    $cc = @((Get-OptionalSetting SENDER_CC 'eio@php-cpa.com.sg') -split '[,;\s]+' | Where-Object { $_ -and $_ -ne $o.To })
    $msg = @{ From = $from; FromName = (Get-SendSetting SENDER_NAME); To = $o.To; Cc = $cc; Subject = $o.Subject; Body = $o.Body; Attachment = $o.Attachment }
    # A custom -Caller without -SentCaller saves no copy, so a mocked send never reaches a real mailbox.
    if (-not $SentCaller -and -not $PSBoundParameters.ContainsKey('Caller')) { $SentCaller = { param($mime) Save-ImapSentCopy $mime } }
    $msg.Mime = ConvertTo-MimeMessage $msg
    Invoke-Send -LaneDir $LaneDir -Channel email -Key $Key -Folder $Folder -Recipient $o.To -File $File -Account $from -Sender {
        & $Caller $msg | Out-Null
        if ($SentCaller) { try { & $SentCaller $msg.Mime | Out-Null } catch { "sent; sent-copy failed: $($_.Exception.Message)" } }
    }
}

function Test-EmailSentCopy {
    # Is a message to this outbox email's recipient in the mailbox's Sent folder, filed at or after $Since? 'sent' when it is, 'missing'
    # when the folder was read and it is not; nothing when the folder cannot be read. A send saves its copy only after the mail server
    # accepts it. The subject narrows the search only when it is plain ASCII: IMAP would mangle any other.
    param([Parameter(Mandatory)][string]$File, [Parameter(Mandatory)][datetime]$Since, [scriptblock]$Caller)
    try {
        $o = Read-Outbox $File
        $day = $Since.ToString('dd-MMM-yyyy', [cultureinfo]::InvariantCulture)
        $from = [DateTimeOffset]::new($Since, [TimeSpan]::FromHours(8))
        $folder = Get-OptionalSetting SENDER_SENT_FOLDER 'Sent Items'
        $found = Use-ImapCaller $Caller {
            param($call)
            & $call "SELECT $(ConvertTo-ImapQuoted $folder)" | Out-Null
            $subject = if ($o.Subject -cmatch '^[ -~]+$') { " SUBJECT $(ConvertTo-ImapQuoted $o.Subject)" }
            $ids = @(((& $call "UID SEARCH TO $(ConvertTo-ImapQuoted $o.To)$subject SINCE $day").Lines | Where-Object { $_ -match '^\* SEARCH\s+\d' }) -replace '^\* SEARCH\s+' -split '\s+' | Where-Object { $_ })
            foreach ($id in $ids) {
                if ((& $call "UID FETCH $id (INTERNALDATE)").Lines -join ' ' -match 'INTERNALDATE "\s*([^"]+)"') {
                    $at = [DateTimeOffset]::ParseExact(($Matches[1].Trim() -replace '([+-])(\d\d)(\d\d)$', '$1$2:$3'), 'd-MMM-yyyy HH:mm:ss zzz', [cultureinfo]::InvariantCulture)
                    if ($at -ge $from) { return $true }
                }
            }
            $false
        }
        if ($found) { 'sent' } else { 'missing' }
    } catch { }
}

function Invoke-ImapConversation {
    # Opens IMAP over implicit TLS (993), logs in, and runs $Script with one command caller: & $call $command [$literal].
    # The caller returns @{ Lines = untagged lines; Literal = the last {N} literal the server sent }, and throws on NO/BAD.
    # Bytes map one to one onto characters (Latin-1), so a literal's {N} stays an exact byte count.
    param([Parameter(Mandatory)][scriptblock]$Script)
    $imapHost = Get-OptionalSetting SENDER_IMAP_HOST (Get-SendSetting SENDER_SMTP_HOST)
    $tcp = [Net.Sockets.TcpClient]::new()
    try {
        if (-not $tcp.ConnectAsync($imapHost, 993).Wait(60000)) { throw "No answer from $imapHost`:993." }
        $ssl = [Net.Security.SslStream]::new($tcp.GetStream())
        $ssl.ReadTimeout = 60000; $ssl.WriteTimeout = 60000
        $ssl.AuthenticateAsClient($imapHost)
        $latin = [Text.Encoding]::Latin1
        $s = @{ Reader = [IO.StreamReader]::new($ssl, $latin, $false, 4096, $true); Writer = [IO.StreamWriter]::new($ssl, $latin, 4096, $true); N = 0 }
        $s.Writer.NewLine = "`r`n"; $s.Writer.AutoFlush = $true
        $call = {
            param([string]$Cmd, [string]$Literal)
            $s.N++; $tag = "t$($s.N)"
            $s.Writer.WriteLine("$tag $Cmd")
            if ($PSBoundParameters.ContainsKey('Literal')) {
                $line = $s.Reader.ReadLine(); if ($line -notmatch '^\+') { throw "Mail server refused: $line" }
                $s.Writer.Write($Literal + "`r`n")
            }
            $lines = [Collections.Generic.List[string]]::new(); $lit = $null
            while ($true) {
                $line = $s.Reader.ReadLine(); if ($null -eq $line) { throw 'The mail server closed the connection.' }
                if ($line.StartsWith("$tag ")) { if ($line -notmatch "^$tag OK") { throw "Mail server refused: $line" }; break }
                $lines.Add($line)
                if ($line -match '\{(\d+)\}$') {
                    $buf = [char[]]::new([int]$Matches[1]); $got = 0
                    while ($got -lt $buf.Length) { $n = $s.Reader.Read($buf, $got, $buf.Length - $got); if ($n -le 0) { throw 'The mail server closed the connection.' }; $got += $n }
                    $lit = [string]::new($buf)
                }
            }
            @{ Lines = $lines.ToArray(); Literal = $lit }
        }
        if ($s.Reader.ReadLine() -notmatch '^\* OK') { throw 'The mail server did not greet.' }
        & $call "LOGIN $(ConvertTo-ImapQuoted (Get-SendSetting SENDER_SMTP_USER)) $(ConvertTo-ImapQuoted (Get-SendSetting SENDER_SMTP_PASSWORD))" | Out-Null
        & $Script $call
        try { $s.Writer.WriteLine('tz LOGOUT') } catch { }
    } finally { $tcp.Dispose() }
}

function Use-ImapCaller([scriptblock]$Caller, [scriptblock]$Work) {
    if ($Caller) { & $Work $Caller } else { Invoke-ImapConversation $Work }
}

function ConvertTo-ImapQuoted([string]$Text) { '"' + ($Text -replace '(["\\])', '\$1') + '"' }

function Save-EmailDraft {
    # Puts the outbox email in the Drafts folder, flagged \Draft, as the message Send-OutreachEmail would send.
    # Returns the draft's id: 16 hex characters from the outbox file's full path, so one file always has one id.
    param([Parameter(Mandatory)][string]$OutboxPath, [scriptblock]$Caller)
    $o = Read-Outbox $OutboxPath
    if (-not $o.Subject) { throw "No 'Subject:' line in $OutboxPath." }
    $full = (Resolve-Path -LiteralPath $OutboxPath).ProviderPath.ToLowerInvariant()
    $id = ([BitConverter]::ToString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($full))) -replace '-').Substring(0, 16).ToLowerInvariant()
    $from = Get-SendSetting SENDER_EMAIL
    $mime = ConvertTo-MimeMessage @{ From = $from; FromName = (Get-SendSetting SENDER_NAME); To = $o.To; Subject = $o.Subject; Body = $o.Body; Attachment = $o.Attachment; OutreachId = $id }
    $folder = Get-OptionalSetting SENDER_DRAFTS_FOLDER 'Drafts'
    Use-ImapCaller $Caller {
        param($call)
        & $call "SELECT $(ConvertTo-ImapQuoted $folder)" | Out-Null
        $hits = @((& $call "UID SEARCH HEADER X-PHP-Outreach-Id $id").Lines | Where-Object { $_ -match '^\* SEARCH\s+\d' })
        if ($hits.Count) { return }
        & $call "APPEND $(ConvertTo-ImapQuoted $folder) (\Draft) {$([Text.Encoding]::ASCII.GetByteCount($mime))}" $mime | Out-Null
    }
    $id
}

function ConvertFrom-QuotedPrintable([string]$Text, [switch]$Header) {
    if ($Header) { $Text = $Text -replace '_', ' ' } else { $Text = $Text -replace '=\r?\n', '' }
    $bytes = [Collections.Generic.List[byte]]::new()
    for ($i = 0; $i -lt $Text.Length; $i++) {
        if ($Text[$i] -eq '=' -and $i + 2 -lt $Text.Length + 0 -and $Text.Substring($i + 1, 2) -match '^[0-9A-Fa-f]{2}$') { $bytes.Add([Convert]::ToByte($Text.Substring($i + 1, 2), 16)); $i += 2 }
        else { $bytes.Add([byte]([int]$Text[$i] -band 255)) }
    }
    , $bytes.ToArray()
}

function Get-TextEncoding([string]$Charset) {
    try { if ($Charset) { [Text.Encoding]::GetEncoding($Charset) } else { [Text.Encoding]::UTF8 } } catch { [Text.Encoding]::UTF8 }
}

function ConvertFrom-EncodedWords([string]$Text) {
    $Text = $Text -replace '(\?=)\s+(=\?)', '$1$2'
    [regex]::Replace($Text, '=\?([^?]+)\?([bBqQ])\?([^?]*)\?=', {
        param($m)
        $bytes = if ($m.Groups[2].Value -in 'b', 'B') { [Convert]::FromBase64String($m.Groups[3].Value) } else { ConvertFrom-QuotedPrintable $m.Groups[3].Value -Header }
        (Get-TextEncoding $m.Groups[1].Value).GetString($bytes)
    })
}

function Split-MimeEntity([string]$Raw) {
    $m = [regex]::Match($Raw, '\r?\n\r?\n')
    $head = if ($m.Success) { $Raw.Substring(0, $m.Index) } else { $Raw }
    $body = if ($m.Success) { $Raw.Substring($m.Index + $m.Length) } else { '' }
    $h = @{}
    foreach ($line in ($head -replace '\r?\n[ \t]+', ' ') -split '\r?\n') {
        if ($line -match '^([^:\s]+):\s*(.*)$' -and -not $h.ContainsKey($Matches[1].ToLower())) { $h[$Matches[1].ToLower()] = $Matches[2].Trim() }
    }
    @{ Headers = $h; Body = $body }
}

function Get-MimeTexts([string]$Raw) {
    # The first text/plain and text/html bodies in a message, decoded; attachments and images are skipped.
    $e = Split-MimeEntity $Raw
    $type = if ($e.Headers['content-type']) { $e.Headers['content-type'] } else { 'text/plain' }
    $found = @{ Plain = $null; Html = $null }
    if ($type -match '(?i)^multipart/' -and $type -match '(?i)boundary="?([^";]+)"?') {
        $b = [regex]::Escape($Matches[1])
        $parts = [regex]::Split($e.Body, "(?m)^--$b(?:--)?[ \t]*\r?$")
        foreach ($p in $parts | Select-Object -Skip 1) {
            $sub = Get-MimeTexts ($p -replace '^\r?\n', '')
            if ($null -eq $found.Plain) { $found.Plain = $sub.Plain }
            if ($null -eq $found.Html) { $found.Html = $sub.Html }
        }
        return $found
    }
    if ($type -notmatch '(?i)^text/(plain|html)' -or $e.Headers['content-disposition'] -match '(?i)^attachment') { return $found }
    $cte = "$($e.Headers['content-transfer-encoding'])".ToLower()
    $bytes = switch ($cte) {
        'base64' { [Convert]::FromBase64String(($e.Body -replace '\s', '')) }
        'quoted-printable' { ConvertFrom-QuotedPrintable $e.Body }
        default { [Text.Encoding]::Latin1.GetBytes($e.Body) }
    }
    if ($null -eq $bytes) { return $found }
    $charset = if ($type -match '(?i)charset="?([^";]+)"?') { $Matches[1] } else { '' }
    $text = (Get-TextEncoding $charset).GetString($bytes)
    if ($type -match '(?i)^text/plain') { $found.Plain = $text } elseif ($type -match '(?i)^text/html') { $found.Html = $text }
    $found
}

function ConvertFrom-HtmlText([string]$Html) {
    $t = $Html -replace '(?is)<(style|script)\b.*?</\1>', ''
    $t = $t -replace '(?i)<br\s*/?>(\r?\n)?', "`n" -replace '(?i)</(p|div)>', "`n" -replace '<[^>]+>', ''
    ([Net.WebUtility]::HtmlDecode($t) -replace '\r\n', "`n").Trim()
}

function Copy-DraftToOutbox {
    # Finds the draft by its id header, copies its recipient, subject and text back into the outbox file, then deletes the draft.
    # Zero or several matches throw before anything is read or changed. Returns the file's new 12-character content hash.
    param([Parameter(Mandatory)][string]$OutboxPath, [Parameter(Mandatory)][string]$Id, [scriptblock]$Caller)
    if ($Id -notmatch '^[0-9A-Za-z]+$') { throw "Not a draft id: $Id" }
    $folder = Get-OptionalSetting SENDER_DRAFTS_FOLDER 'Drafts'
    Use-ImapCaller $Caller {
        param($call)
        & $call "SELECT $(ConvertTo-ImapQuoted $folder)" | Out-Null
        $hits = @((& $call "UID SEARCH HEADER X-PHP-Outreach-Id $Id").Lines | ForEach-Object { if ($_ -match '^\* SEARCH\s*(.*)$') { $Matches[1] -split '\s+' | Where-Object { $_ } } })
        if ($hits.Count -eq 0) { throw "Draft not found in $folder for id $Id." }
        if ($hits.Count -gt 1) { throw "Draft found twice in $folder for id $Id (UIDs $($hits -join ', '))." }
        $uid = [int]$hits[0]
        $raw = (& $call "UID FETCH $uid (BODY.PEEK[])").Literal
        if (-not $raw) { throw "Draft $uid came back empty." }
        $e = Split-MimeEntity $raw
        $toValue = ConvertFrom-EncodedWords "$($e.Headers['to'])"
        $to = if ($toValue -match '<([^>]+)>') { $Matches[1].Trim() } else { ($toValue -split '[,;\s]')[0] }
        if (-not $to) { throw "Draft $uid has no recipient." }
        $subject = ConvertFrom-EncodedWords "$($e.Headers['subject'])"
        if (-not $subject) { throw "Draft $uid has no subject." }
        $texts = Get-MimeTexts $raw
        $text = if ($null -ne $texts.Plain) { $texts.Plain } elseif ($null -ne $texts.Html) { ConvertFrom-HtmlText $texts.Html } else { throw "Draft $uid has no text." }
        $body = ($text -replace '\r\n', "`n").Trim()
        if (-not $body) { throw "Draft $uid has an empty body; $OutboxPath left unchanged." }
        # Attachment: counts only in the header lines, before the first blank line.
        $attachment = $null
        foreach ($line in (Get-Content -LiteralPath $OutboxPath -Encoding utf8)) { if (-not $line.Trim()) { break }; if ($line -match '^Attachment:') { $attachment = $line; break } }
        $out = @("To: $to", "Subject: $subject") + @($attachment | Where-Object { $_ }) + @('', $body)
        [IO.File]::WriteAllText($OutboxPath, ($out -join "`n") + "`n", [Text.UTF8Encoding]::new($false))
        & $call "UID STORE $uid +FLAGS.SILENT (\Deleted)" | Out-Null
        & $call "UID EXPUNGE $uid" | Out-Null
    }
    (Get-FileHash -LiteralPath $OutboxPath -Algorithm SHA256).Hash.Substring(0, 12)
}

Export-ModuleMember -Function Send-OutreachEmail, Send-SmtpMessage, Test-EmailSentCopy, ConvertTo-MimeMessage, Save-EmailDraft, Copy-DraftToOutbox
