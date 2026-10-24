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
        $head + @("Content-Type: multipart/mixed; boundary=`"$b`"", '', "--$b") + $text + @(
            "--$b"
            "Content-Type: $type; name=`"$name`""
            'Content-Transfer-Encoding: base64'
            "Content-Disposition: attachment; filename=`"$name`""
            ''
            (ConvertTo-Base64Lines ([IO.File]::ReadAllBytes($Message.Attachment)))
            "--$b--"
        )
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
        & $say "RCPT TO:<$($Message.To)>" 250, 251
        & $say 'DATA' 354
        $body = (ConvertTo-MimeMessage $Message) -split "`r`n" | ForEach-Object { if ($_.StartsWith('.')) { ".$_" } else { $_ } }
        $state.Writer.Write(($body -join "`r`n") + "`r`n.`r`n")
        & $read 250
        try { $state.Writer.WriteLine('QUIT') } catch { }
    } finally { $tcp.Dispose() }
}

function Send-OutreachEmail {
    # Returns the result: sent, failed or unknown. Throws without sending when a check refuses it.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Folder, [Parameter(Mandatory)][string]$File,
        [scriptblock]$Caller = { param($m) Send-SmtpMessage $m }
    )
    $o = Read-Outbox $File
    if (-not $o.Subject) { throw "No 'Subject:' line in $File." }
    $from = Get-SendSetting SENDER_EMAIL
    $msg = @{ From = $from; FromName = (Get-SendSetting SENDER_NAME); To = $o.To; Subject = $o.Subject; Body = $o.Body; Attachment = $o.Attachment }
    Invoke-Send -LaneDir $LaneDir -Channel email -Key $Key -Folder $Folder -Recipient $o.To -File $File -Account $from -Sender { & $Caller $msg }
}

Export-ModuleMember -Function Send-OutreachEmail, ConvertTo-MimeMessage
