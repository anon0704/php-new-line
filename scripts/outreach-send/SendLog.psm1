# The only writer of a lane's send logs (sends-<channel>.csv). Every send goes:
# Start-Send (checks, then an 'attempting' row, under one lock) -> the actual send -> Complete-Send.
# An 'attempting' row is written before the send so a crash can never lead to a second send.

Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')

$script:Channels = @('email', 'whatsapp', 'linkedin', 'portal', 'call')
$script:Capped = @('email', 'whatsapp')
$script:ReplaceLimit = 10   # at most this many never-left sends a day give their place back, so bad numbers cannot lift the cap
$script:NeverLeft = 'no LID|numberExists'   # the gateway says the number is not on WhatsApp: nothing was sent, and it is never retried
$script:NoSession = 'Session status is not as expected'   # the gateway refused outright: nothing was sent, and it is retried
$script:DailyCap = 27   # the target 30-day average
$script:MaxDay = 54     # a day may send this many while the 30 days before it average under 27
$script:Rolling30Limit = 900   # backstops under the Spam Control Act's bulk lines: 1,000 in 30 days and 10,000 in a year
$script:YearLimit = 9855       # 27 x 365
$script:StaleMinutes = 15
$script:Columns = 'time', 'key', 'folder', 'account', 'recipient', 'file', 'hash', 'result', 'error'

function Get-SendFault([string]$Message) {
    # 'session': the gateway refused outright. 'recipient': this recipient can never be sent to. Otherwise nothing.
    if ($Message -match $script:NoSession) { 'session' } elseif ($Message -match "$script:NeverLeft|^Recipient refused") { 'recipient' }
}

function Get-SendDays([string]$WorkspaceDir) {
    # Email and WhatsApp items attempted per day ('yyyy-MM-dd'), across every lane.
    $days = @{}
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($ch in $script:Capped) {
            foreach ($g in Read-SendLog $lane.FullName $ch | Where-Object { $_.result -eq 'attempting' -and $_.time.Length -ge 10 } | Group-Object { $_.time.Substring(0, 10) }, key, file) {
                $days[$g.Group[0].time.Substring(0, 10)]++
            }
        }
    }
    $days
}

function Get-DailyCap {
    # 54 while the 30 days before the day average under 27, else 27; never past 900 in 30 days or 9,855 in 365 days.
    param([datetime]$Day = (Get-SgNow), [string]$WorkspaceDir = $env:WORKSPACE_DIR, [hashtable]$Days)
    if ($null -eq $Days) { $Days = Get-SendDays $WorkspaceDir }
    $s29 = 0; $s30 = 0; $s364 = 0
    for ($i = 1; $i -le 364; $i++) {
        $n = [int]$Days[$Day.Date.AddDays(-$i).ToString('yyyy-MM-dd')]; $s364 += $n
        if ($i -le 30) { $s30 += $n }; if ($i -le 29) { $s29 += $n }
    }
    $cap = if ($s30 -lt 30 * $script:DailyCap) { $script:MaxDay } else { $script:DailyCap }
    [Math]::Max(0, [Math]::Min($cap, [Math]::Min($script:Rolling30Limit - $s29, $script:YearLimit - $s364)))
}

function Set-NoticeCaller([scriptblock]$Caller) { $script:NoticeCaller = $Caller }   # tests: where per-send notices go instead of the gateway

function Get-SgNow { [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([datetime]::UtcNow, 'Singapore Standard Time') }

function Get-SendSetting {
    # A sender setting from the environment, else the php-new-line section of the shared secrets file (SECRETS_FILE),
    # else the env block of ~/.claude/settings.json (scheduled tasks do not load that file). Throws when it is not set anywhere.
    param([Parameter(Mandatory)][string]$Name, [string]$SettingsPath = (Join-Path $HOME '.claude/settings.json'),
        [string]$SecretsPath = $(if ($env:SECRETS_FILE) { $env:SECRETS_FILE } else { [Environment]::GetEnvironmentVariable('SECRETS_FILE', 'User') }))
    $v = [Environment]::GetEnvironmentVariable($Name)
    if (-not $v -and $SecretsPath -and (Test-Path -LiteralPath $SecretsPath)) {
        $section = (Get-Content -LiteralPath $SecretsPath -Raw | ConvertFrom-Json).'php-new-line'
        if ($section) { $v = $section.$Name }
    }
    if (-not $v -and (Test-Path -LiteralPath $SettingsPath)) {
        $envBlock = (Get-Content -LiteralPath $SettingsPath -Raw | ConvertFrom-Json).env
        if ($envBlock) { $v = $envBlock.$Name }
    }
    if (-not $v) { throw "Setting $Name is not set (see docs/setup.md)." }
    $v
}

function Read-Outbox {
    # An outbox file: 'To: <email or mobile>', for email a 'Subject: ...' line, then a blank line and the body.
    param([Parameter(Mandatory)][string]$File)
    $lines = Get-Content -LiteralPath $File -Encoding utf8
    $head = [ordered]@{}; $i = 0
    while ($i -lt $lines.Count -and $lines[$i] -match '^(To|Subject|Attachment):\s*(.*)$') { $head[$Matches[1]] = $Matches[2].Trim(); $i++ }
    if ($head.To) { $head.To = $head.To -replace '\s+\([^()]*\)$' }   # a note after the address is not part of it
    if (-not $head.To) { throw "No 'To:' line in $File." }
    # An attachment is named relative to the prospect folder, the parent of outbox/.
    $att = if ($head.Attachment) { Join-Path (Split-Path (Split-Path $File -Parent) -Parent) $head.Attachment } else { '' }
    [pscustomobject]@{ To = $head.To; Subject = $head.Subject; Attachment = $att; Body = ($lines[$i..($lines.Count)] -join "`n").Trim() }
}

function Get-SendLogPath([string]$LaneDir, [string]$Channel) {
    if ($Channel -notin $script:Channels) { throw "Unknown channel '$Channel'." }
    Join-Path $LaneDir "sends-$Channel.csv"
}

function Read-SendLog([string]$LaneDir, [string]$Channel) {
    $p = Get-SendLogPath $LaneDir $Channel
    if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() }
}

function Add-SendRow([string]$LaneDir, [string]$Channel, [hashtable]$Fields) {
    $row = [ordered]@{}
    foreach ($c in $script:Columns) { $row[$c] = if ($Fields.ContainsKey($c)) { [string]$Fields[$c] } else { '' } }
    if (-not $row.time) { $row.time = (Get-SgNow).ToString('s') }
    [pscustomobject]$row | Export-Csv -LiteralPath (Get-SendLogPath $LaneDir $Channel) -Append -NoTypeInformation -Encoding utf8
}

function Get-SendPart([string]$Channel, [string]$File) {
    # A prospect can have several WhatsApp messages (whatsapp.txt, whatsapp-2.txt, ...) and emails (email.txt, email-2.txt);
    # each is its own send, told apart by the file's leaf name; so is each LinkedIn item (linkedin-<type>-<n>.txt). Other channels have one send per prospect.
    if ($Channel -in 'whatsapp', 'email', 'linkedin' -and $File) { Split-Path $File -Leaf } else { '' }
}

function Get-LastSend([string]$LaneDir, [string]$Channel, [string]$Key, [string]$File = '') {
    # With a WhatsApp file, the last row of that message; otherwise the prospect's last row on the channel.
    $part = Get-SendPart $Channel $File
    Read-SendLog $LaneDir $Channel | Where-Object key -EQ $Key |
        Where-Object { -not $part -or (Get-SendPart $Channel $_.file) -eq $part } | Select-Object -Last 1
}

function Get-OpenSends {
    # Sends whose result nobody knows: 'unknown', or 'attempting' left over from a crash.
    param([Parameter(Mandatory)][string]$LaneDir, [string[]]$Channel = $script:Channels)
    $now = Get-SgNow
    foreach ($ch in $Channel) {
        foreach ($g in (Read-SendLog $LaneDir $ch | Group-Object { "$($_.key)|$(Get-SendPart $ch $_.file)" })) {
            $last = $g.Group[-1]
            $stale = $last.result -eq 'attempting' -and ($now - [datetime]$last.time).TotalMinutes -ge $script:StaleMinutes
            if ($last.result -eq 'unknown' -or $stale) { [pscustomobject]@{ Channel = $ch; Key = $last.key; Folder = $last.folder; Time = $last.time; File = $last.file } }
        }
    }
}

function Get-SentToday {
    # Email and WhatsApp items attempted today across every lane in the workspace (R5); a retried item counts once. One that
    # clearly never left (up to ReplaceLimit) is left out, so another takes its place; Get-SendDays still counts it.
    param([Parameter(Mandatory)][string]$WorkspaceDir)
    $since = (Get-SgNow).Date   # log times are ISO, so they compare as text and a bad row cannot throw
    $n = 0; $freed = 0
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        foreach ($ch in $script:Capped) {
            foreach ($g in Read-SendLog $lane.FullName $ch | Where-Object { $_.time -ge $since.ToString('s') } | Group-Object key, file) {
                if ($g.Group.result -notcontains 'attempting') { continue }
                if (-not (Test-HoldsPlace $g.Group $ch)) { $freed++ } else { $n++ }
            }
        }
    }
    $n += [Math]::Max(0, $freed - $script:ReplaceLimit)
    $n
}

function Read-ItemToday([string]$LaneDir, [string]$Channel, [string]$Key, [string]$File, [string]$Result, [datetime]$Now = (Get-SgNow)) {
    $part = Get-SendPart $Channel $File; $today = $Now.ToString('yyyy-MM-dd')
    Read-SendLog $LaneDir $Channel | Where-Object { $_.result -eq $Result -and $_.key -eq $Key -and $_.time.StartsWith($today) -and (Get-SendPart $Channel $_.file) -eq $part }
}

function Get-AttemptStart([string]$LaneDir, [string]$Channel, [string]$Key, [string]$File, [switch]$Latest) {
    # When the item was first attempted: the gateway check looks for the message from then on. -Latest: its newest attempt.
    $row = @(Read-SendLog $LaneDir $Channel | Where-Object { $_.result -eq 'attempting' -and $_.key -eq $Key -and (Get-SendPart $Channel $_.file) -eq (Get-SendPart $Channel $File) })[$(if ($Latest) { -1 } else { 0 })]
    if ($row) { [datetime]$row.time }
}

function Test-HoldsPlace($Rows, [string]$Channel) {
    # One item's log rows for today: attempted, and not one that clearly never left.
    $Rows.result -contains 'attempting' -and -not ($Channel -eq 'whatsapp' -and $Rows[-1].result -eq 'failed' -and $Rows[-1].error -match "$script:NeverLeft|$script:NoSession")
}

function Get-WhatsAppRamp([string]$WorkspaceDir) {
    # The warm-up of a new sending number, from `whatsapp_ramp_start: yyyy-MM-dd` and `whatsapp_ramp: n,n,...` in rules/sales-plan.md.
    # $null: neither is there. A pair that cannot be read allows nothing.
    $f = Join-Path $WorkspaceDir 'rules/sales-plan.md'
    if (-not (Test-Path -LiteralPath $f)) { return }
    $t = try { Get-Content -LiteralPath $f -Raw -Encoding utf8 -ErrorAction Stop } catch { 'whatsapp_ramp:' }
    if ($t -notmatch '\bwhatsapp_ramp(_start)?\b`?[ \t]*:') { return }   # a mention without a key sets nothing
    $list = if ($t -match '(?m)\bwhatsapp_ramp\b`?[ \t]*:[ \t]*`?(\d+(?:[ \t]*,[ \t]*\d+)*)(?=[ \t]*(?:`|\r?$))') { $Matches[1] }   # a stray character voids the whole list
    $from = [datetime]::MinValue
    $dated = $t -match '\bwhatsapp_ramp_start\b`?\s*:\s*`?(\d{4}-\d\d-\d\d)' -and [datetime]::TryParseExact($Matches[1], 'yyyy-MM-dd', [cultureinfo]::InvariantCulture, 'None', [ref]$from)
    if ($list -and $dated) { @{ From = $from; Values = [int[]]($list -split ',') } } else { @{ From = [datetime]::MinValue; Values = [int[]]@(0) } }
}

function Get-WhatsAppLimit($Ramp, [datetime]$Day) {
    # The WhatsApp messages a day allows: by day from the start, the last value holding; nothing before the start. No ramp, no limit.
    if (-not $Ramp) { return [int]::MaxValue }
    $i = ($Day.Date - $Ramp.From).Days
    if ($i -lt 0) { 0 } else { $Ramp.Values[[Math]::Min($i, $Ramp.Values.Count - 1)] }
}

function Get-WhatsAppToday([string]$WorkspaceDir) {
    # WhatsApp messages attempted today across every lane that hold a place.
    $since = (Get-SgNow).Date.ToString('s'); $n = 0
    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $n += @(Read-SendLog $lane.FullName whatsapp | Where-Object { $_.time -ge $since } | Group-Object key, file | Where-Object { Test-HoldsPlace $_.Group whatsapp }).Count
    }
    $n
}

function Get-WhatsAppRoom([string]$WorkspaceDir, [datetime]$Now = (Get-SgNow)) {
    # The WhatsApp messages the warm-up still allows today.
    $ramp = Get-WhatsAppRamp $WorkspaceDir
    if (-not $ramp) { return [int]::MaxValue }
    [Math]::Max(0, (Get-WhatsAppLimit $ramp $Now) - (Get-WhatsAppToday $WorkspaceDir))
}

function Test-AttemptedToday([string]$LaneDir, [string]$Channel, [string]$Key, [string]$File) {
    # The item already holds one of today's places, so sending it again takes no other.
    $part = Get-SendPart $Channel $File; $today = (Get-SgNow).ToString('yyyy-MM-dd')
    Test-HoldsPlace @(Read-SendLog $LaneDir $Channel | Where-Object { $_.key -eq $Key -and $_.time.StartsWith($today) -and (Get-SendPart $Channel $_.file) -eq $part }) $Channel
}

function Get-RetryAt {
    # When a failed WhatsApp send (already in the log) is tried again: 30 minutes on, for a gateway fault or a timeout, up to 3 retries, before 20:00. Otherwise nothing.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel, [Parameter(Mandatory)][string]$Key, [string]$File = '', [string]$Message = '', [datetime]$Now = (Get-SgNow))
    if ($Channel -ne 'whatsapp' -or $Message -match $script:NeverLeft -or $Message -notmatch '(?i)connection (dropped|refused|reset)|\b5\d\d\b|timed? ?out') { return }
    $failed = @(Read-ItemToday $LaneDir $Channel $Key $File failed $Now).Count
    $at = $Now.AddMinutes(30)
    if ($failed -le 3 -and $at.Date -eq $Now.Date -and $at.Hour -lt 20) { $at }
}

function Get-ReplyOwner([string]$LaneDir) {
    $md = Join-Path $LaneDir 'lane.md'
    if (-not (Test-Path -LiteralPath $md)) { return '' }
    $m = Select-String -LiteralPath $md -Pattern '^\s*reply_owner:\s*(\S.*)$' | Select-Object -First 1
    if ($m) { $m.Matches[0].Groups[1].Value.Trim() } else { '' }
}

function Get-NotifyMode([string]$LaneDir) {
    # How a lane tells the owner about sends: per-send, daily, both or off. Missing or unrecognised is daily.
    $md = Join-Path $LaneDir 'lane.md'
    if (-not (Test-Path -LiteralPath $md)) { return 'daily' }
    $m = Select-String -LiteralPath $md -Pattern '^\s*notify:\s*(\S+)' | Select-Object -First 1
    $v = if ($m) { $m.Matches[0].Groups[1].Value.Trim().ToLower() }
    if ($v -in 'per-send', 'daily', 'both', 'off') { $v } else { 'daily' }
}

function Get-LinkedInSettings {
    # The linkedin_* settings in WORKSPACE_DIR/rules/sales-plan.md, as `key: value` anywhere in a line. A missing one is $null (no limit).
    param([Parameter(Mandatory)][string]$WorkspaceDir)
    $f = Join-Path $WorkspaceDir 'rules/sales-plan.md'
    $t = if (Test-Path -LiteralPath $f) { Get-Content -LiteralPath $f -Raw -Encoding utf8 } else { '' }
    $get = { param($k, $v) if ($t -match "\b$k\b`?\s*:\s*`?$v") { $Matches } }
    $s = @{}
    foreach ($k in 'messages_day', 'requests_day', 'messages_week', 'requests_week', 'inmail_day') { $m = & $get "linkedin_$k" '(\d+)'; $s[$k] = if ($m) { [int]$m[1] } }
    $w = & $get 'linkedin_window' '(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})'
    $g = & $get 'linkedin_gap_minutes' '(\d+)(?:\s*-\s*\d+)?'
    $r = & $get 'linkedin_ramp' '(\d+)\s*,\s*(\d+)'
    [pscustomobject]@{ MessagesDay = $s.messages_day; RequestsDay = $s.requests_day; MessagesWeek = $s.messages_week; RequestsWeek = $s.requests_week; InMailDay = $s.inmail_day; Ramp = $(if ($r) { @([int]$r[1], [int]$r[2]) })
        WindowStart = $(if ($w) { $w[1] }); WindowEnd = $(if ($w) { $w[2] }); GapMinutes = $(if ($g) { [int]$g[1] }) }
}

function Get-LinkedInType([string]$File) { if ([IO.Path]::GetFileName($File) -match '^linkedin-([a-z]+)') { $Matches[1] } else { 'note' } }

function Test-LinkedInSendable([string]$Ws, [string]$Key, [string]$File, [datetime]$Now) {
    # '' or the reason a LinkedIn send may not go: one account, so every lane counts together (KTD3).
    $set = Get-LinkedInSettings $Ws; $type = Get-LinkedInType $File
    $lanes = @(Get-ChildItem -LiteralPath (Join-Path $Ws 'lanes') -Directory -ErrorAction SilentlyContinue)
    foreach ($l in $lanes) { if (@(Get-OpenSends $l.FullName linkedin).Count) { return "linkedin is stopped until an unknown send in lane $($l.Name) is resolved" } }
    $rows = @($lanes | ForEach-Object { Read-SendLog $_.FullName linkedin })
    $tries = @($rows | Where-Object result -EQ 'attempting')
    if ($set.WindowStart -and ($Now.ToString('HH:mm') -lt $set.WindowStart.PadLeft(5, '0') -or $Now.ToString('HH:mm') -ge $set.WindowEnd.PadLeft(5, '0'))) { return "LinkedIn goes only between $($set.WindowStart) and $($set.WindowEnd)" }
    $last = $tries | Sort-Object time | Select-Object -Last 1
    if ($set.GapMinutes -and $last -and ($Now - [datetime]$last.time).TotalMinutes -lt $set.GapMinutes) { return "LinkedIn needs $($set.GapMinutes) minutes between sends" }
    if ($set.Ramp) {
        # The ramp caps all LinkedIn items a day, by week since the first attempt in any lane.
        $began = ($rows | Where-Object result -EQ 'attempting' | Sort-Object time | Select-Object -First 1).time
        $wk = if ($began) { [int][Math]::Floor(($Now.Date - ([datetime]$began).Date).TotalDays / 7) } else { 0 }
        if ($wk -lt $set.Ramp.Count) {
            $day = @($tries | Where-Object { $_.time -ge $Now.Date.ToString('s') -and -not ($_.key -eq $Key -and $_.file -eq $File) } | Group-Object key, file).Count
            if ($day + 1 -gt $set.Ramp[$wk]) { return "the LinkedIn ramp limit of $($set.Ramp[$wk]) a day is reached" }
        }
    }
    $kind = if ($type -eq 'note') { 'Requests' } else { 'Messages' }
    foreach ($per in @{ Day = $Now.Date; Week = $Now.Date.AddDays(-(([int]$Now.DayOfWeek + 6) % 7)) }.GetEnumerator()) {
        $limit = $set."$kind$($per.Key)"
        if ($null -eq $limit) { continue }
        $since = $per.Value.ToString('s')
        $first = @($tries | Where-Object { $_.time -ge $since -and ((Get-LinkedInType $_.file) -eq 'note') -eq ($type -eq 'note') } | Group-Object key, file | ForEach-Object { $_.Group[0] })
        $add = if ($first | Where-Object { $_.key -eq $Key -and $_.file -eq $File }) { 0 } else { 1 }
        if ($first.Count + $add -gt $limit) { return "the LinkedIn $($kind.ToLower()) limit of $limit a $($per.Key.ToLower()) is reached" }
    }
    if ($type -eq 'inmail') {
        $c = $rows | Where-Object { $_.result -eq 'sent' -and $_.error -match 'credits-left: (\d+)' } | Sort-Object time | Select-Object -Last 1
        if ($c -and [int]($c.error -replace '.*credits-left: (\d+).*', '$1') -eq 0) { return 'no InMail credits are left' }
        $today = @($tries | Where-Object { $_.time -ge $Now.Date.ToString('s') -and (Get-LinkedInType $_.file) -eq 'inmail' -and -not ($_.key -eq $Key -and $_.file -eq $File) } | Group-Object key, file).Count
        if ($set.InMailDay -and $today + 1 -gt $set.InMailDay) { return "the LinkedIn InMail limit of $($set.InMailDay) a day is reached" }
        if ($rows | Where-Object { $_.key -eq $Key -and (Get-LinkedInType $_.file) -eq 'inmail' } | Group-Object file | Where-Object { $_.Group[-1].result -ne 'failed' }) { return 'this prospect already has an InMail' }
    }
    ''
}

function ConvertTo-Digits([string]$Number) { ($Number -replace '[^\d]', '') -replace '^65(?=\d{8}$)', '' }

function Get-WhatsAppContact([string]$File) { (Get-SendPart whatsapp $File) -replace '-\d+(?=\.txt$)', '' }   # whatsapp-2.txt -> whatsapp.txt; whatsapp2-2.txt -> whatsapp2.txt

function Get-PackFault([string]$File) {
    # '' or the reason a text outbox file may not go: a leftover [placeholder]. A PDF or image is binary, so its brackets are syntax.
    if (-not $File -or -not (Test-Path -LiteralPath $File) -or [IO.Path]::GetExtension($File) -in '.pdf', '.png', '.jpg', '.jpeg') { return '' }
    if ((Get-Content -LiteralPath $File -Raw) -match '\[[^\]\r\n]+\]') { "placeholder $($Matches[0])" } else { '' }
}

function Test-Sendable {
    # Returns '' when the send may go, otherwise the reason it may not (R6, R8, R10, R13, and R5 for email and WhatsApp).
    # An email, WhatsApp or LinkedIn send whose company has no valid hook arm in the register never goes.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel,
        [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Folder,
        [Parameter(Mandatory)][string]$Recipient, [string]$File = '', [int]$Count = 1, [datetime]$Now = (Get-SgNow)
    )
    # Count: how many capped messages this send goes on to use today (a multi-message WhatsApp checks all up front).
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    if (Test-Path -LiteralPath (Join-Path $ws 'send-stop')) { return 'sending is stopped (send-stop file)' }
    if (-not (Get-ReplyOwner $LaneDir)) { return 'lane.md names no reply_owner' }
    # A number that asked to stop, in any lane's do-not-contact.csv (written by the reply desk), is never sent to; matched on its last 8 digits.
    if ($Channel -ne 'call' -and $Recipient -notmatch '@' -and (ConvertTo-Digits ([string]$Recipient)).Length -ge 7) {
        $tail = { param($n) $d = ConvertTo-Digits ([string]$n); $d.Substring([Math]::Max(0, $d.Length - 8)) }
        $want = & $tail $Recipient
        foreach ($l in Get-ChildItem -LiteralPath (Join-Path $ws 'lanes') -Directory -ErrorAction SilentlyContinue) {
            $f = Join-Path $l.FullName 'do-not-contact.csv'
            # An unreadable file is matched as raw text instead, so one bad file never stops every send but a listed number is still caught.
            $blocked = try { (Test-Path -LiteralPath $f) -and (Import-Csv -LiteralPath $f | Where-Object { (& $tail $_.number) -eq $want }) } catch { $raw = try { Get-Content -LiteralPath $f -Raw } catch { "" }; $raw -match [regex]::Escape($want) }
            if ($blocked) { return "number is in do-not-contact.csv ($($l.Name))" }
        }
    }
    $contacts = Join-Path $LaneDir "prospects/$Folder/contacts.md"
    if (-not (Test-Path -LiteralPath $contacts)) { return "no contacts.md for $Folder" }
    $text = Get-Content -LiteralPath $contacts -Raw
    # A mobile is matched on its digits, so '9123 4567' and '+65 91234567' in contacts.md both count.
    if ($Recipient -match '^\+?[\d ]+$') {
        $digits = ConvertTo-Digits $Recipient
        $numbers = [regex]::Matches($text, '\+?\d[\d ]{6,}\d') | ForEach-Object { ConvertTo-Digits $_.Value }
        $found = $digits -in $numbers
    } else {
        # An email address or link must match a whole entry, so info@acme.com never matches info@acme.com.sg.
        $tokens = $text -split '[\s<>()\[\],;"*`]+' | ForEach-Object { ($_ -replace '^(mailto|e-?mail):', '').TrimEnd('.', ':') }
        $found = [bool]($tokens | Where-Object { $_ -ieq $Recipient })
    }
    if (-not $found) { return "recipient '$Recipient' is not in $Folder/contacts.md" }
    if ($File) {
        if (-not (Test-Path -LiteralPath $File)) { return "file not found: $File" }
        $fault = Get-PackFault $File; if ($fault) { return "$fault in $File" }
    }
    if ($Channel -in 'email', 'whatsapp', 'linkedin') {
        $arm = (Get-Company $LaneDir $Key).hook_arm
        if (-not (Test-HookArm $arm)) { return "no hook arm ($((Get-HookArmList) -join ', ')) in the register for $Key" }
    }
    $last = Get-LastSend $LaneDir $Channel $Key $File
    if ($Channel -ne 'call' -and $last -and $last.result -ne 'failed') { return "already $($last.result) on $Channel" }
    $part = Get-SendPart $Channel $File
    if ($Channel -eq 'email' -and (Read-SendLog $LaneDir email | Where-Object { $_.key -eq $Key -and $_.recipient -ieq $Recipient -and (Get-SendPart email $_.file) -ne $part })) { return "already emailed $Recipient" }
    # WhatsApp 2 (whatsapp2*.txt) never goes to WhatsApp 1's number (whatsapp*.txt), nor the other way round.
    if ($Channel -eq 'whatsapp') {
        $contact = Get-WhatsAppContact $File; $digits = ConvertTo-Digits $Recipient
        if (Read-SendLog $LaneDir whatsapp | Where-Object { $_.key -eq $Key -and (ConvertTo-Digits $_.recipient) -eq $digits -and (Get-WhatsAppContact $_.file) -ne $contact }) { return "already sent a WhatsApp to $Recipient" }
    }
    if (@(Get-OpenSends $LaneDir $Channel).Count) { return "$Channel is stopped until an unknown send is resolved" }
    if ($Channel -in $script:Capped) {
        $add = [Math]::Max(0, $Count - [int](Test-AttemptedToday $LaneDir $Channel $Key $File))
        $cap = Get-DailyCap -WorkspaceDir $ws
        if ((Get-SentToday $ws) + $add -gt $cap) { return "today's cap of $cap is reached" }
        if ($Channel -eq 'whatsapp' -and $add -gt (Get-WhatsAppRoom $ws $Now)) { return "today's WhatsApp warm-up limit is reached" }
    }
    if ($Channel -eq 'linkedin') { return Test-LinkedInSendable $ws $Key $File $Now }
    ''
}

function Invoke-WithSendLock([string]$WorkspaceDir, [scriptblock]$Body) {
    $path = Join-Path $WorkspaceDir 'send.lock'
    $deadline = (Get-Date).AddSeconds(60)
    while ($true) {
        try { $fs = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None'); break }
        catch [IO.IOException] { if ((Get-Date) -gt $deadline) { throw 'Another send is holding send.lock.' }; Start-Sleep -Milliseconds 200 }
    }
    try { & $Body } finally { $fs.Dispose() }
}

function Start-Send {
    # Checks the send and writes its 'attempting' row in one locked step. Throws if the send may not go.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel,
        [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Folder,
        [Parameter(Mandatory)][string]$Recipient, [string]$File = '', [string]$Account = '', [int]$Count = 1
    )
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    Invoke-WithSendLock $ws {
        $why = Test-Sendable -LaneDir $LaneDir -Channel $Channel -Key $Key -Folder $Folder -Recipient $Recipient -File $File -Count $Count
        if ($why) { throw "Not sent: $why." }
        $hash = if ($File) { (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash.Substring(0, 12) } else { '' }
        Add-SendRow $LaneDir $Channel @{ key = $Key; folder = $Folder; account = $Account; recipient = $Recipient; file = $File; hash = $hash; result = 'attempting' }
    }
}

function Complete-Send {
    # Records how a send ended (sent, failed or unknown); also used to resolve an unknown send.
    # The first successful send on any channel moves the prospect to 'sent' (R9).
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel,
        [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][ValidateSet('sent', 'failed', 'unknown')][string]$Result,
        [string]$Message = '', [string]$Actor = 'agent', [string]$File = ''
    )
    # File: for a multi-message WhatsApp, which message this result is for.
    $last = Get-LastSend $LaneDir $Channel $Key $File
    if (-not $last) { throw "No send started for $Key on $Channel." }
    Add-SendRow $LaneDir $Channel @{ key = $Key; folder = $last.folder; account = $last.account; recipient = $last.recipient; file = $last.file; hash = $last.hash; result = $Result; error = $Message }
    if ($Result -eq 'sent') {
        $row = Get-Company $LaneDir $Key
        if ($row -and $row.status -in @('pack-ready', 'approved')) { Set-ProspectStatus -LaneDir $LaneDir -Key $Key -To 'sent' -Actor $Actor }
    }
    # The per-send notice (lane notify: per-send or both). It reports the result and never changes the send.
    try {
        if ((Get-NotifyMode $LaneDir) -in 'per-send', 'both' -and -not ($Result -eq 'failed' -and (Get-RetryAt $LaneDir $Channel $Key $last.file $Message -Now ([datetime](Get-LastSend $LaneDir $Channel $Key $File).time)))) {
            Import-Module (Join-Path $PSScriptRoot 'SendNotice.psm1')   # loaded here because SendNotice imports SendLog
            $notice = @{ LaneDir = $LaneDir; Channel = $Channel; Key = $Key; Result = $Result; Last = $last; Message = $Message }
            if ($script:NoticeCaller) { $notice.Caller = $script:NoticeCaller }
            Send-SendNotice @notice
        }
    } catch { }
}

function Invoke-Send {
    # Start-Send, run the sender, Complete-Send. The sender returns nothing (or a warning to log) on success and throws on failure;
    # a TimeoutException (or any exception whose message says timed out) is logged as unknown.
    # A Verifier asks the gateway after an error: 'sent' means it went, 'missing' means it did not, nothing keeps the result.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel,
        [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Folder,
        [Parameter(Mandatory)][string]$Recipient, [string]$File = '', [string]$Account = '', [int]$Count = 1,
        [Parameter(Mandatory)][scriptblock]$Sender, [scriptblock]$Verifier
    )
    Start-Send -LaneDir $LaneDir -Channel $Channel -Key $Key -Folder $Folder -Recipient $Recipient -File $File -Account $Account -Count $Count
    try { $err = [string](& $Sender); $result = 'sent' }
    catch {
        $err = "$($_.Exception.Message) $($_.ErrorDetails.Message)".Trim()   # the gateway's reply body says why
        $timeout = $_.Exception -is [TimeoutException] -or $_.Exception.InnerException -is [TimeoutException] -or $err -match 'timed? ?out'
        $result = if ($timeout) { 'unknown' } else { 'failed' }
        $seen = if ($Verifier) { try { & $Verifier } catch { } }
        if ($seen -eq 'sent') { $result = 'sent'; $err = "found at the gateway after: $err" } elseif ($seen -eq 'missing') { $result = 'failed' }
    }
    Complete-Send -LaneDir $LaneDir -Channel $Channel -Key $Key -Result $result -Message $err -File $File
    $result
}

Export-ModuleMember -Function Get-WhatsAppRamp, Get-WhatsAppLimit, Get-WhatsAppRoom, Get-SendFault,Get-WhatsAppContact, Get-SendPart, Get-LastSend, Get-DailyCap, Get-SendDays, Get-SendSetting, Read-Outbox, Get-SgNow, Read-SendLog, Get-OpenSends, Get-SentToday, Test-AttemptedToday, Get-RetryAt, Get-AttemptStart, Get-LinkedInSettings, Get-ReplyOwner, Get-NotifyMode, Set-NoticeCaller, Get-PackFault, Test-Sendable, Start-Send, Complete-Send, Invoke-Send
