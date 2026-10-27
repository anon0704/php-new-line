# Builds an invented test workspace (no real companies or people) at $Out. Nothing in it can reach anyone:
# every address is @example.com and the mailbox is a folder, not a server.
# Lanes: resume-test (AE1), rotation-test (AE2), review-test (AE3, missing draft, no early stop).
param([Parameter(Mandatory)][string]$Out)
$repo = Join-Path $PSScriptRoot '..\..\..\..'
Import-Module (Join-Path $repo 'scripts\prospect-engine\Register.psm1') -Force
$fence = '```'
function New-Lane([string]$Slug, [int]$Target) {
    $lane = Join-Path $Out "lanes\$Slug"
    New-Item -ItemType Directory -Force (Join-Path $lane 'reports'), (Join-Path $lane 'prospects') | Out-Null
    Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
        "# $Slug (invented test lane)", '', 'First-contact pack: email, WhatsApp, job-portal application.', '', 'reply_owner: Test Owner', '',
        '## Angle rotation', '', '| Row | Angle |', '|---|---|', '| 1 | Cash per project |', '| 2 | Month-end close |', '| 3 | Payroll accuracy |', '',
        "${fence}prospect-collection", 'collector: test', 'sources: test=d_x', 'refresh_days: 30', "daily_target: $Target", 'meeting_target: 4', 'approved: 2026-10-23 test', $fence)
    $lane
}
function Add-Prospect($Lane, [string]$Id, [string]$Name, [string]$Status) {
    $key = "UEN:T90CH$Id"; $folder = "$($Name.ToLower() -replace '[^a-z0-9]+','-')-t90ch$($Id.ToLower())"
    Add-Company $Lane @{ key = $key; uen = "T90CH$Id"; name = "$Name PTE. LTD." }
    $path = 'qualified', 'selected', 'contacts-found', 'pack-ready'
    foreach ($s in $path[0..([array]::IndexOf($path, $Status))]) { Set-ProspectStatus $Lane $key $s -Actor engine }
    $d = Join-Path $Lane "prospects\$folder"; New-Item -ItemType Directory -Force $d | Out-Null
    if ($Status -ne 'selected') { Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @("# Contacts: $Name PTE. LTD.", '', "- Email: owner@$($Name.ToLower() -replace '[^a-z0-9]+','').example.com (published-exact)", '- Mobile: +65 9000 0100 (published)') }
    $d
}

# AE1: five prospects stopped part-way: three contacts-found, two selected.
$l = New-Lane 'resume-test' 5
foreach ($p in @(@('01', 'Alder Works', 'contacts-found'), @('02', 'Birch Supply', 'contacts-found'), @('03', 'Cedar Fit', 'contacts-found'), @('04', 'Dune Print', 'selected'), @('05', 'Elm Freight', 'selected'))) { Add-Prospect $l $p[0] $p[1] $p[2] | Out-Null }

# AE2: five selected prospects, a three-row rotation table.
$l = New-Lane 'rotation-test' 5
foreach ($p in @(@('11', 'Fern Glass'), @('12', 'Gale Tiles'), @('13', 'Hazel Pipes'), @('14', 'Iris Paint'), @('15', 'Jade Lifts'))) { Add-Prospect $l $p[0] $p[1] 'selected' | Out-Null }

# Review lane: three pack-ready prospects, each with an email outbox file; the third also has a job-portal item.
$l = New-Lane 'review-test' 3
$i = 21
foreach ($n in 'Kite Labels', 'Lark Boards', 'Moss Crates') {
    $d = Add-Prospect $l "$i" $n 'pack-ready'; $i++
    New-Item -ItemType Directory -Force (Join-Path $d 'outbox') | Out-Null
    $addr = "owner@$($n.ToLower() -replace '[^a-z0-9]+','').example.com"
    Set-Content (Join-Path $d 'outbox\email.txt') -Encoding utf8 -Value @("To: $addr", "Subject: One view of cash for $n", '', 'Hello,', '', 'We set up accounting that tracks cash per project.', '', 'Would a 30-minute chat help?', '', 'Test Sender')
    Set-Content (Join-Path $d 'text-pack.md') -Encoding utf8 -Value @("# $n text pack", '', '## WhatsApp 1', '', 'Hi, quick idea on cash per project. Open to a chat?')
}
Add-Content (Join-Path $l 'prospects\moss-crates-t90ch23\contacts.md') -Value '- Job posting: https://jobs.example.com/moss-accounts-executive'
Set-Content (Join-Path $l 'prospects\moss-crates-t90ch23\portal-answers.md') -Encoding utf8 -Value @('# Portal answers: Moss Crates', '', '| Question | Type | Proposed answer |', '|---|---|---|', '| Years of accounting experience | free text | 20 years |')

# A folder-backed mailbox for Save-EmailDraft and Copy-DraftToOutbox. Dot-source it, then pass $MockImap as -Caller.
Set-Content (Join-Path $Out 'mock-mailbox.ps1') -Encoding utf8 -Value @'
# Usage: . <ws>/mock-mailbox.ps1; Save-EmailDraft -OutboxPath $f -Caller $MockImap
$script:Box = Join-Path $PSScriptRoot 'mailbox'; New-Item -ItemType Directory -Force $script:Box | Out-Null
$box = $script:Box
$MockImap = {
    param($cmd, $lit)
    $nl = [Environment]::NewLine
    if ($cmd -like 'APPEND*') { $n = @(Get-ChildItem $box).Count + 1; Set-Content (Join-Path $box ("{0:000}.eml" -f $n)) -Value $lit -NoNewline -Encoding Latin1; return @{ Lines = @(); Literal = $null } }
    if ($cmd -like 'UID SEARCH*') {
        $id = ($cmd -split ' ')[-1]
        $hits = Get-ChildItem $box | Where-Object { (Get-Content $_.FullName -Raw) -match "X-PHP-Outreach-Id: $id" } | ForEach-Object { [int]$_.BaseName }
        return @{ Lines = @("* SEARCH $($hits -join ' ')"); Literal = $null }
    }
    if ($cmd -like 'UID FETCH*') { $u = [int](($cmd -split ' ')[2]); return @{ Lines = @("* 1 FETCH (UID $u BODY[] {1}", ')'); Literal = (Get-Content (Join-Path $box ("{0:000}.eml" -f $u)) -Raw -Encoding Latin1) } }
    if ($cmd -like 'UID EXPUNGE*') { $u = [int](($cmd -split ' ')[2]); Remove-Item (Join-Path $box ("{0:000}.eml" -f $u)) }
    @{ Lines = @(); Literal = $null }
}
'@
# Simulates the owner editing a draft in the mailbox, or deleting it: edit-draft.ps1 -Mailbox <dir> -Find Hello -Replace Dear | -Delete -Find <text>
Set-Content (Join-Path $Out 'edit-draft.ps1') -Encoding utf8 -Value @'
# Simulates the owner in the mailbox. Edit: -Find <body word> -Replace <new word> on the draft addressed to -To. Delete: -Delete -To <address>.
param([string]$Mailbox, [Parameter(Mandatory)][string]$To, [string]$Find, [string]$Replace, [switch]$Delete)
foreach ($f in Get-ChildItem $Mailbox -Filter *.eml) {
    $t = Get-Content $f.FullName -Raw -Encoding Latin1
    if ($t -notmatch [regex]::Escape("To: <$To>")) { continue }
    if ($Delete) { Remove-Item $f.FullName; continue }
    $at = $t.IndexOf("`r`n`r`n"); $head = $t.Substring(0, $at + 4)
    $body = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(($t.Substring($at + 4) -replace '\s'))) -replace [regex]::Escape($Find), $Replace
    $b64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($body)) -replace '.{76}', "$&`r`n"
    Set-Content $f.FullName -Value ($head + $b64) -NoNewline -Encoding Latin1
}
'@
"fixture at $Out"
