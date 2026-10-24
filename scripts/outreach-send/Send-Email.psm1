# Sends one outbox email exactly as written, through SendLog's checks and log (U2).
# The default caller uses SMTP with STARTTLS; tests pass their own -Caller so nothing reaches the network.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')

function Send-SmtpMessage {
    param([Parameter(Mandatory)]$Message)
    $client = [Net.Mail.SmtpClient]::new((Get-SendSetting SENDER_SMTP_HOST), [int](Get-SendSetting SENDER_SMTP_PORT))
    $client.EnableSsl = $true
    $client.Timeout = 60000
    $client.Credentials = [Net.NetworkCredential]::new((Get-SendSetting SENDER_SMTP_USER), (Get-SendSetting SENDER_SMTP_PASSWORD))
    try { $client.Send($Message) } finally { $client.Dispose() }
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
    $msg = [Net.Mail.MailMessage]::new([Net.Mail.MailAddress]::new($from, (Get-SendSetting SENDER_NAME)), [Net.Mail.MailAddress]::new($o.To))
    $msg.Subject = $o.Subject
    $msg.Body = $o.Body
    if ($o.Attachment) { $msg.Attachments.Add([Net.Mail.Attachment]::new((Join-Path (Split-Path $File -Parent) $o.Attachment))) }
    try {
        Invoke-Send -LaneDir $LaneDir -Channel email -Key $Key -Folder $Folder -Recipient $o.To -File $File -Account $from -Sender { & $Caller $msg }
    } finally { $msg.Dispose() }
}

Export-ModuleMember -Function Send-OutreachEmail
