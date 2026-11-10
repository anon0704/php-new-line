# Builds an invented test workspace (no real companies or people) at $Out for the pack-check WhatsApp cases.
# The rules come from the real workspace at run time ($env:WORKSPACE_DIR/rules), so none of their text lives in the repo.
param([Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
if (-not $env:WORKSPACE_DIR) { throw 'Set WORKSPACE_DIR to the business workspace first; its rules/ are copied.' }
New-Item -ItemType Directory -Force $Out | Out-Null
Copy-Item -Recurse -Force (Join-Path $env:WORKSPACE_DIR 'rules') (Join-Path $Out 'rules')
$png = [byte[]](137, 80, 78, 71, 13, 10, 26, 10)

function New-Prospect([string]$Lane, [string]$Folder, [string]$Name, [string[]]$WhatsApp) {
    $d = Join-Path $Lane "prospects\$Folder"; New-Item -ItemType Directory -Force $d | Out-Null
    Set-Content (Join-Path $d 'text-pack.md') -Encoding utf8 -Value (@("# $Name`: first-contact text pack", '', '## Cold WhatsApp', '') + $WhatsApp)
    [IO.File]::WriteAllBytes((Join-Path $d 'workflow-image.png'), $png)
    Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @("# $Name contacts", '', '- WhatsApp +65 9000 0000, company mobile, published on the company site (invented test number).')
}

$bca = Join-Path $Out 'lanes\bca-test'; New-Item -ItemType Directory -Force $bca | Out-Null
Set-Content (Join-Path $bca 'lane.md') -Encoding utf8 -Value @('# bca-test (invented test lane)', '', 'First-contact pack: cold WhatsApp, call script, email, LinkedIn connection note and the standalone image (items as defined in rules/messaging.md). No job-portal PDF.', '', 'reply_owner: Test Owner')
New-Prospect $bca 'ostrava-fitout-t90test03c' 'Ostrava Fitout' @(
    '### Message 1', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm.', '',
    'I understand Ostrava runs office fit-outs with specialist trade sub-contractors.', '',
    'We set up AI that reads each supplier invoice and matches it to the PO and delivery order.', '',
    '### Message 2 (with workflow-image.png)', '',
    'This is how it would run for Ostrava: AI reads and matches, your books are updated, and only the exceptions come to your accounts person.', '',
    'Would you like to know more?')
New-Prospect $bca 'pemberly-me-t90test04d' 'Pemberly M&E' @(
    '### Message 1', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm.', '',
    'I understand Pemberly runs M&E installations for commercial buildings.', '',
    'We set up AI that reads supplier invoices and matches them to your POs.', '',
    '### Message 2 (with workflow-image.png)', '',
    'This is how it would run for Pemberly: AI reads and matches, and only the exceptions come to your accounts person.', '',
    'Could we book a free 30-minute call next week? Reply STOP and I will not message again.')
New-Prospect $bca 'ravensworth-interiors-t90test05e' 'Ravensworth Interiors' @(
    '### Message 1 (with workflow-image.png)', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm.', '',
    'I understand Ravensworth runs residential renovations, so every job brings its own supplier invoices.', '',
    'This picture shows how we would set up AI to read each invoice, match it to the job and send only the exceptions to your accounts person.', '',
    'Would you like to know more?')
New-Prospect $bca 'tamsin-glazing-t90test07g' 'Tamsin Glazing' @(
    'Hi, this is Letitia from Paul Hype Page, an accounting firm.', '',
    'I understand Tamsin installs glass facades on commercial towers, with a supplier invoice behind every panel order.', '',
    'We set up AI that reads supplier invoices and matches them to your POs.', '',
    '(send workflow-image.png next)', '',
    'This is how it would run for Tamsin: AI reads and matches, and only the exceptions come to your accounts person.', '',
    'Would you like to know more?')

$jp = Join-Path $Out 'lanes\jobs-test'; New-Item -ItemType Directory -Force $jp | Out-Null
Set-Content (Join-Path $jp 'lane.md') -Encoding utf8 -Value @('# jobs-test (invented test lane)', '', 'The pack uses the five first-contact items defined in `rules/messaging.md`: submission PDF, first outreach email, first cold WhatsApp, first-call script and LinkedIn connection note.', '', 'reply_owner: Test Owner')
New-Prospect $jp 'quillmore-trading-t90test06f' 'Quillmore Trading' @(
    '### Message 1', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm.', '',
    'I understand Quillmore runs a wholesale trading business with many suppliers.', '',
    'We set up AI that reads supplier invoices and matches them to your POs.', '',
    '### Message 2 (with workflow-image.png)', '',
    'This is how it would run for Quillmore: AI reads and matches, and only the exceptions come to your accounts person.', '',
    'Would you like to know more?')
# Email cases: lane email-test, each prospect with contacts.md and an email item.
function New-EmailProspect([string]$Folder, [string]$Name, [string[]]$Contacts, [string[]]$Email, [string[]]$Images) {
    $d = Join-Path $em "prospects\$Folder"; New-Item -ItemType Directory -Force $d | Out-Null
    Set-Content (Join-Path $d 'identity.md') -Encoding utf8 -Value @("# $Name", '', 'Invented test company. Rotation row: 1.')
    if ($Contacts) { Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value (@("# $Name contacts", '', '## Email contacts', '') + $Contacts) }
    if ($Email) { Set-Content (Join-Path $d 'text-pack.md') -Encoding utf8 -Value (@("# $Name`: first-contact text pack", '', '## First outreach email', '') + $Email) }
    foreach ($i in $Images) { [IO.File]::WriteAllBytes((Join-Path $d $i), $png) }
}
$em = Join-Path $Out 'lanes\email-test'; New-Item -ItemType Directory -Force $em | Out-Null
Set-Content (Join-Path $em 'lane.md') -Encoding utf8 -Value @('# email-test (invented test lane)', '', '| Row | WhatsApp | Email |', '|---|---|---|', "| 1 | Keying and matching | Seeing what's owed |", '', 'First-contact pack: cold WhatsApp, email and the standalone image (items as defined in rules/messaging.md).', '', 'reply_owner: Test Owner', 'follow_up_days: 3')
$sig = @('', 'Letitia', 'Paul Hype Page')
New-EmailProspect 'arden-build-t92test01a' 'Arden Build' @('1. Alan Teo, managing director: alan@ardenbuild.test (published-exact)', '2. Sara Lee, finance manager: sara@ardenbuild.test (published-exact)') (@(
    '### Email 1 (to alan@ardenbuild.test, with email-image.png)', '', 'Subject: Arden Build: seeing what clients owe', '',
    'Hi Alan,', '', 'I noticed Arden Build runs several fit-out jobs at once, each with its own progress claims.', '', 'We set up AI that:',
    '- reads each progress claim and payment as it arrives', '- shows what every client owes, job by job', '- flags overdue amounts to your accounts team', '',
    'The picture shows how it would run for Arden.', '', 'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig + @('',
    '### Email 2 (to sara@ardenbuild.test, with email-image.png)', '', 'Subject: Arden Build receivables, job by job', '',
    'Hi Sara,', '', 'I noticed your team tracks client payments across many concurrent fit-out jobs.', '', 'For a finance manager, we set up AI that:',
    '- matches incoming payments to progress claims', '- keeps an up-to-date owed-by-client view', '- leaves only the exceptions for you to check', '',
    'The picture shows how it would work for your team.', '', 'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig) @('email-image.png')
New-EmailProspect 'birch-joinery-t92test02b' 'Birch Joinery' @('1. Ken Ho, director: ken@birchjoinery.test (published-exact)') (@(
    '### Email 1 (to ken@birchjoinery.test, with email-image.png)', '', 'Subject: Birch Joinery: what clients owe', '',
    'Hi Ken,', '', 'I noticed Birch Joinery takes deposits and stage payments on custom joinery orders.', '', 'We set up AI that:',
    '- reads each invoice and payment', '- shows what every client owes, order by order', '',
    'The picture shows how it would run for Birch.', '', 'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig) @('email-image.png')
New-EmailProspect 'cobalt-electrical-t92test03c' 'Cobalt Electrical' @('1. Wei Tan, director: wei@cobalt.test (published-exact)', '2. Joy Lim, accounts head: joy@cobalt.test (published-exact)') (@(
    '### Email 1 (to wei@cobalt.test, with email-image.png)', '', 'Subject: Cobalt Electrical: what clients owe', '',
    'Hi Wei,', '', 'I noticed Cobalt runs electrical works for several contractors at once.', '', 'We set up AI that shows what every client owes, job by job.', '',
    'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig + @('', 'To stop these emails, reply unsubscribe.', '',
    '### Email 2 (to joy@cobalt.test, with email-image.png)', '', 'Subject: Cobalt receivables by job', '',
    'Hi [Name],', '', 'I noticed your team chases payments across many electrical jobs.', '', 'We set up AI that keeps an owed-by-client view up to date.', '',
    'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig) @('email-image.png')
New-EmailProspect 'dunmore-glass-t92test04d' 'Dunmore Glass' @('1. Raj Nair, director: raj@dunmore.test (published-exact)') (@(
    '### Email 1 (to raj@dunmore.test, with whatsapp-image.png, angle: Keying and matching)', '', 'Subject: Dunmore Glass: supplier invoices', '',
    'Hi Raj,', '', 'I noticed Dunmore orders glass panels from many suppliers.', '', 'We set up AI that reads supplier invoices and matches them to your POs.', '',
    'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig) @('whatsapp-image.png')
New-EmailProspect 'elm-interiors-t92test05e' 'Elm Interiors' $null $null @()

# Two-number WhatsApp cases: lane wa2-test, each prospect with a WhatsApp contacts list.
$wa = Join-Path $Out 'lanes\wa2-test'; New-Item -ItemType Directory -Force $wa | Out-Null
Set-Content (Join-Path $wa 'lane.md') -Encoding utf8 -Value @('# wa2-test (invented test lane)', '', 'First-contact pack: cold WhatsApp and the standalone image (items as defined in rules/messaging.md).', '', 'reply_owner: Test Owner', 'follow_up_days: 3')
function New-WaProspect([string]$Folder, [string]$Name, [string[]]$Numbers, [string[]]$WhatsApp) {
    $d = Join-Path $wa "prospects\$Folder"; New-Item -ItemType Directory -Force $d | Out-Null
    Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value (@("# $Name contacts", '', '## WhatsApp contacts', '') + $Numbers)
    Set-Content (Join-Path $d 'text-pack.md') -Encoding utf8 -Value (@("# $Name`: first-contact text pack", '', '## Cold WhatsApp', '') + $WhatsApp)
    [IO.File]::WriteAllBytes((Join-Path $d 'workflow-image.png'), $png)
}
$two = @('1. +65 9000 0101, director''s own mobile, published on the company site', '2. +65 8000 0102, the company''s WhatsApp button, published on the company site')
$w1 = @('### WhatsApp 1 (to +65 9000 0101)', '', '#### Message 1', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm. I understand you run window installations across many homes.', '', '#### Message 2 (with workflow-image.png)', '', 'This is how AI would read each supplier invoice and match it to the job. Would you like to know more?')
$w2 = @('', '### WhatsApp 2 (to +65 8000 0102)', '', '#### Message 1', '', 'Hello, Letitia here from Paul Hype Page. Your team handles many short installation jobs, each with its own supplier bills.', '', '#### Message 2 (with workflow-image.png)', '', 'Here is how we would set up AI so only the exceptions reach your accounts person. Shall I share more?')
New-WaProspect 'alder-windows-t93test01a' 'Alder Windows' $two ($w1 + $w2)
New-WaProspect 'brook-doors-t93test02b' 'Brook Doors' $two $w1
New-WaProspect 'cedar-glass-t93test03c' 'Cedar Glass' $two ($w1 + @('') + ($w1 -replace '9000 0101', '8000 0102' -replace 'WhatsApp 1', 'WhatsApp 2'))
New-WaProspect 'delta-grilles-t93test04d' 'Delta Grilles' @('1. +65 9000 0104, director''s own mobile, published on the company site') @('### Message 1', '', 'Hi, this is Letitia from Paul Hype Page, an accounting firm. I understand you make window grilles for many homes.', '', '### Message 2 (with workflow-image.png)', '', 'This is how AI would read each supplier invoice and match it to the job. Would you like to know more?')

# Chain-run case: lane chain-test, one prospect with only a role-inbox Email contact and no WhatsApp contact.
$ch = Join-Path $Out 'lanes\chain-test'; New-Item -ItemType Directory -Force $ch | Out-Null
Set-Content (Join-Path $ch 'lane.md') -Encoding utf8 -Value @('# chain-test (invented test lane)', '', '| Row | WhatsApp | Email |', '|---|---|---|', "| 1 | Keying and matching | Seeing what's owed |", "| 2 | Chasing late payers | Job-by-job margins |", '', 'First-contact pack: cold WhatsApp, email and the standalone image (items as defined in rules/messaging.md).', '', 'reply_owner: Test Owner', 'follow_up_days: 3')
$fd = Join-Path $ch 'prospects\fern-tiling-t92test06f'; New-Item -ItemType Directory -Force $fd | Out-Null
Set-Content (Join-Path $fd 'identity.md') -Encoding utf8 -Value @('# Fern Tiling', '', 'Invented test company. Rotation row: 2.')
Set-Content (Join-Path $fd 'contacts.md') -Encoding utf8 -Value @('# Fern Tiling contacts', '', '## Email contacts', '', '1. info@ferntiling.test, role inbox (dns-valid-only)')
Set-Content (Join-Path $fd 'text-pack.md') -Encoding utf8 -Value (@('# Fern Tiling: first-contact text pack', '', '## First outreach email', '', '### Email 1 (to info@ferntiling.test, with email-image.png)', '', 'Subject: Fern Tiling: job-by-job margins', '', 'Hi there,', '', 'I noticed Fern Tiling quotes tiling jobs for several contractors at once.', '', 'We set up AI that shows the margin on every job as supplier bills arrive.', '', 'Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?') + $sig)
[IO.File]::WriteAllBytes((Join-Path $fd 'email-image.png'), $png)

# LinkedIn case: lane li-test, one prospect with two LinkedIn contacts lines; line 1's item has a body over 400 characters, line 2's item is missing.
$li = Join-Path $Out 'lanes\li-test'; New-Item -ItemType Directory -Force $li | Out-Null
Set-Content (Join-Path $li 'lane.md') -Encoding utf8 -Value @('# li-test (invented test lane)', '', 'sales_navigator: yes', 'linkedin_roles: owner, finance head', '', 'First-contact pack: the LinkedIn message and the LinkedIn connection note (items as defined in rules/messaging.md) and the standalone image.', '', 'reply_owner: Test Owner')
$ld = Join-Path $li 'prospects\juniper-tiling-t94test01a'; New-Item -ItemType Directory -Force (Join-Path $ld 'outbox') | Out-Null
Set-Content (Join-Path $ld 'identity.md') -Encoding utf8 -Value @('# Juniper Tiling', '', 'Invented test company.')
Set-Content (Join-Path $ld 'contacts.md') -Encoding utf8 -Value @('# Juniper Tiling contacts', '', '## LinkedIn contacts', '', '1. https://www.linkedin.com/in/ada-test, Ada Test, owner, senior, not Open, inmail', '2. https://www.linkedin.com/in/ben-test, Ben Test, finance head, mid, not Open, note')
Set-Content (Join-Path $ld 'outbox\linkedin-inmail-1.txt') -Encoding utf8 -Value (@('To: https://www.linkedin.com/in/ada-test', 'Subject: Juniper Tiling: seeing what clients owe', '', 'Hi Ada,', '') + @(1..12 | ForEach-Object { 'Juniper quotes tiling jobs for several contractors at once, so we set up AI that reads each progress claim and payment and shows what every client owes.' }))
[IO.File]::WriteAllBytes((Join-Path $ld 'workflow-image.png'), $png)

"fixture at $Out"
