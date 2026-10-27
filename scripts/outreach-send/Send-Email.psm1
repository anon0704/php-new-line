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
    )
    $text = @(
        'Content-Type: text/plain; charset=utf-8'
        'Content-Transfer-Encoding: base64'
        ''
        (ConvertTo-Base64Lines ([Text.Encoding]::UTF8.GetBytes($Message.Body)))
    )
    $lines = if (-not $Message.Attachment) { $head + $text } else {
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
        foreach ($rcpt in @($Message.To) + @($Message.Cc)) { if ($rcpt) { & $say "RCPT TO:<$rcpt>" 250, 251 } }
        & $say 'DATA' 354
        $body = $Message.Mime -split "`r`n" | ForEach-Object { if ($_.StartsWith('.')) { ".$_" } else { $_ } }
        $state.Writer.Write(($body -join "`r`n") + "`r`n.`r`n")
        & $read 250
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

Export-ModuleMember -Function Send-OutreachEmail, ConvertTo-MimeMessage
