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
"fixture at $Out"
