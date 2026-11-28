# Asks for each sending setting and saves it in your Claude settings file (~/.claude/settings.json),
# so nobody has to edit JSON by hand. Passwords, keys and tokens are typed hidden and never printed.
# Press Enter to keep a value that is already set. A dated backup of the file is made first.
# Run it yourself in a terminal:  pwsh -File scripts/outreach-send/Set-SendSettings.ps1
param([string]$SettingsPath = (Join-Path $HOME '.claude/settings.json'))

$fields = @(
    @{ Name = 'SENDER_NAME'; Ask = 'Sender full name (shown to prospects)' }
    @{ Name = 'SENDER_EMAIL'; Ask = 'Sender email address' }
    @{ Name = 'SENDER_SMTP_HOST'; Ask = 'Mail server for sending (from your email provider, e.g. smtp.example.com)' }
    @{ Name = 'SENDER_SMTP_PORT'; Ask = 'Mail server port (usually 465 or 587)' }
    @{ Name = 'SENDER_SMTP_USER'; Ask = 'Mail login (usually the full email address)' }
    @{ Name = 'SENDER_SMTP_PASSWORD'; Ask = 'Mail password'; Secret = $true }
    @{ Name = 'SENDER_IMAP_HOST'; Ask = 'Optional: mail server for the Sent copy (Enter = the sending server)' }
    @{ Name = 'SENDER_SENT_FOLDER'; Ask = 'Optional: Sent folder name (Enter = Sent Items)' }
    @{ Name = 'WAHA_URL'; Ask = 'WAHA address (e.g. http://127.0.0.1:3002)' }
    @{ Name = 'WAHA_API_KEY'; Ask = 'WAHA API key'; Secret = $true }
    @{ Name = 'WAHA_SESSION'; Ask = 'WAHA session name of the sending number' }
    @{ Name = 'OWNER_MOBILE'; Ask = 'Your mobile number for the 8:30 morning report (Singapore, e.g. 91234567)' }
    @{ Name = 'REPORT_TO'; Ask = 'Optional: WhatsApp group id (ends @g.us) or mobile to send the morning report to (Enter = your mobile)' }
    @{ Name = 'CHASE_SLOT_HOURS'; Ask = 'Two meeting hours offered in reply drafts, 24-hour clock (e.g. 11:00,15:30)' }
    @{ Name = 'TELEGRAM_BOT_TOKEN'; Ask = 'Telegram bot token (from @BotFather)'; Secret = $true }
    @{ Name = 'TELEGRAM_CHAT_ID'; Ask = 'Telegram chat id for the pings' }
)

$json = if (Test-Path -LiteralPath $SettingsPath) { Get-Content -LiteralPath $SettingsPath -Raw | ConvertFrom-Json } else { [pscustomobject]@{} }
if (-not $json.env) { $json | Add-Member -NotePropertyName env -NotePropertyValue ([pscustomobject]@{}) }

foreach ($f in $fields) {
    $has = [bool]$json.env.($f.Name)
    $prompt = $f.Ask + $(if ($has) { ' [set; Enter keeps it]' } else { '' })
    $v = if ($f.Secret) { $s = Read-Host -Prompt $prompt -AsSecureString; if ($s.Length) { ConvertFrom-SecureString $s -AsPlainText } } else { Read-Host -Prompt $prompt }
    if ($v) { $json.env | Add-Member -NotePropertyName $f.Name -NotePropertyValue $v.Trim() -Force }
}

if (Test-Path -LiteralPath $SettingsPath) { Copy-Item -LiteralPath $SettingsPath "$SettingsPath.$(Get-Date -Format 'yyyyMMdd-HHmmss').bak" }
$json | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $SettingsPath -Encoding utf8
"Saved. Restart Claude Code so new sessions see the settings, then run scripts/outreach-send/Test-SendSetup.ps1."
