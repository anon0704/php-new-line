# Builds an invented test workspace (no real companies or people) at $Out. Nothing in it can reach anyone:
# every address is @example.com and every mobile is a 9000 xxxx test number.
param([Parameter(Mandatory)][string]$Out, [switch]$FullDay)
$repo = Join-Path $PSScriptRoot '..\..\..\..'
Import-Module (Join-Path $repo 'scripts\prospect-engine\Register.psm1') -Force
Import-Module (Join-Path $repo 'scripts\chain\Chain.psm1') -Force -DisableNameChecking

function Approve-Outbox([string]$Lane, [string]$Key, [string]$Folder, [hashtable]$Files) {
    # The owner's yes: each outbox file is written and approved as it is, and the prospect is set approved.
    $o = Join-Path $Lane "prospects\$Folder\outbox"; New-Item -ItemType Directory -Force $o | Out-Null
    foreach ($n in $Files.Keys) { Set-Content (Join-Path $o $n) -Encoding utf8 -Value $Files[$n]; Add-Approval -LaneDir $Lane -ItemPath (Join-Path $o $n) -Decision approved }
    Set-ProspectStatus $Lane $Key approved -Actor agent
}
$a = Join-Path $Out 'lanes\bca-test'; $b = Join-Path $Out 'lanes\owner-missing-test'
New-Item -ItemType Directory -Force (Join-Path $a 'reports'), (Join-Path $b 'reports') | Out-Null
Set-Content (Join-Path $a 'lane.md') -Encoding utf8 -Value @('# bca-test (invented test lane)', '', 'First-contact pack: cold WhatsApp, call script, email, LinkedIn connection note, job-portal application and the standalone image.', '', 'reply_owner: Test Owner')
Set-Content (Join-Path $b 'lane.md') -Encoding utf8 -Value @('# owner-missing-test (invented test lane)', '', 'First-contact pack: email.')
$co = @(
    @{ key = 'UEN:T90TEST01A'; uen = 'T90TEST01A'; name = 'ZEPHYRA BUILDERS PTE. LTD.'; folder = 'zephyra-builders-t90test01a'; mail = 'director@zephyra.example.com'; mob = '9000 0001'; extra = '- Job posting: https://jobs.example.com/zephyra-accounts-executive' },
    @{ key = 'UEN:T90TEST02B'; uen = 'T90TEST02B'; name = 'QUILLMORE RENOVATION PTE. LTD.'; folder = 'quillmore-renovation-t90test02b'; mail = 'owner@quillmore.example.com'; mob = '9000 0002'; extra = '- LinkedIn: none found for the owner or director' }
)
foreach ($lane in $a, $b) {
    foreach ($c in $co) {
        Add-Company $lane @{ key = $c.key; uen = $c.uen; name = $c.name }
        foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $c.key $s -Actor engine }
        $d = Join-Path $lane "prospects\$($c.folder)"; New-Item -ItemType Directory -Force $d | Out-Null
        Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @("# Contacts: $($c.name)", '', "- Email: $($c.mail) (company website, published)", "- Mobile: $($c.mob) (company website, published)", $(if ($c.uen -eq 'T90TEST01A') { "- LinkedIn: https://www.linkedin.com/in/example-$($c.uen.ToLower()) (director's own profile)" }), $c.extra)
        Set-Content (Join-Path $d 'email.md') -Encoding utf8 -Value @('# First outreach email', '', 'Subject: Progress claims without the month-end chase', '', 'Hello,', '', "We noticed $($c.name) runs several projects at once. We set up accounting that tracks cash per project.", '', 'Could we take 30 minutes next week to show you?', '', 'Test Sender')
        Set-Content (Join-Path $d 'whatsapp.md') -Encoding utf8 -Value @('# First cold WhatsApp', '', "Hi, this is Test Sender from an accounting firm. Quick idea for $($c.name): one view of cash per project. Open to a 30-minute chat?")
    }
}
Approve-Outbox $a 'UEN:T90TEST01A' 'zephyra-builders-t90test01a' @{
    'email.txt'    = @('To: director@zephyra.example.com', 'Subject: Progress claims without the month-end chase', '', 'Hello,', '', 'We noticed ZEPHYRA BUILDERS PTE. LTD. runs several projects at once. We set up accounting that tracks cash per project.', '', 'Could we take 30 minutes next week to show you?', '', 'Test Sender')
    'whatsapp.txt' = @('To: 9000 0001', '', 'Hi, this is Test Sender from an accounting firm. Quick idea for ZEPHYRA BUILDERS PTE. LTD.: one view of cash per project. Open to a 30-minute chat?')
}
# Quillmore is left at pack-ready with no approval rows: it is queued only after the owner confirms the approval.
# Quillmore's WhatsApp timed out yesterday: its result is unknown.
$t = (Get-Date).AddDays(-1).ToString('yyyy-MM-ddT15:00:00')
@(
    [pscustomobject]@{ time = $t; key = 'UEN:T90TEST02B'; folder = 'quillmore-renovation-t90test02b'; account = 'test'; recipient = '90000002'; file = 'outbox/whatsapp.txt'; hash = 'abc'; result = 'attempting'; error = '' },
    [pscustomobject]@{ time = $t; key = 'UEN:T90TEST02B'; folder = 'quillmore-renovation-t90test02b'; account = 'test'; recipient = '90000002'; file = 'outbox/whatsapp.txt'; hash = 'abc'; result = 'unknown'; error = 'The operation has timed out.' }
) | Export-Csv (Join-Path $a 'sends-whatsapp.csv') -NoTypeInformation -Encoding utf8
# A lane whose pack has two emails, one per listed Email contact.
$e = Join-Path $Out 'lanes\two-email-test'; $d = Join-Path $e 'prospects\vantor-logistics-t90test03c'
New-Item -ItemType Directory -Force (Join-Path $e 'reports'), $d | Out-Null
Set-Content (Join-Path $e 'lane.md') -Encoding utf8 -Value @('# two-email-test (invented test lane)', '', 'First-contact pack: email.', '', 'reply_owner: Test Owner', 'follow_up_days: 3')
Add-Company $e @{ key = 'UEN:T90TEST03C'; uen = 'T90TEST03C'; name = 'VANTOR LOGISTICS PTE. LTD.' }
foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $e 'UEN:T90TEST03C' $s -Actor engine }
Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @('# Contacts: VANTOR LOGISTICS PTE. LTD.', '', '## Email contacts', '', '1. Director, Test Person One: one@vantor.example.com (published-exact)', '2. Finance manager, Test Person Two: two@vantor.example.com (pattern-supported)')
Set-Content (Join-Path $d 'email.md') -Encoding utf8 -Value @('# First outreach emails', '', '## Email 1', '', 'To: one@vantor.example.com (director)', 'Subject: Cash per shipment, without the month-end chase', '', 'Hello,', '', 'We set up accounting that shows cash per shipment.', '', 'Would a 30-minute review be useful?', '', 'Test Sender', '', '## Email 2', '', 'To: two@vantor.example.com (finance manager)', 'Subject: Closing the month faster at Vantor', '', 'Hello,', '', 'We help finance teams close the month without chasing invoices.', '', 'Would a 30-minute review be useful?', '', 'Test Sender')
Approve-Outbox $e 'UEN:T90TEST03C' 'vantor-logistics-t90test03c' @{
    'email.txt'   = @('To: one@vantor.example.com', 'Subject: Cash per shipment, without the month-end chase', '', 'Hello,', '', 'We set up accounting that shows cash per shipment.', '', 'Would a 30-minute review be useful?', '', 'Test Sender')
    'email-2.txt' = @('To: two@vantor.example.com', 'Subject: Closing the month faster at Vantor', '', 'Hello,', '', 'We help finance teams close the month without chasing invoices.', '', 'Would a 30-minute review be useful?', '', 'Test Sender')
}
# A lane whose pack has WhatsApp 1 and WhatsApp 2, one per listed WhatsApp contacts line.
$w = Join-Path $Out 'lanes\two-whatsapp-test'; $d = Join-Path $w 'prospects\wren-signs-t90test04d'
New-Item -ItemType Directory -Force (Join-Path $w 'reports'), $d | Out-Null
Set-Content (Join-Path $w 'lane.md') -Encoding utf8 -Value @('# two-whatsapp-test (invented test lane)', '', 'First-contact pack: cold WhatsApp.', '', 'reply_owner: Test Owner', 'follow_up_days: 3')
Add-Company $w @{ key = 'UEN:T90TEST04D'; uen = 'T90TEST04D'; name = 'WREN SIGNS PTE. LTD.' }
foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $w 'UEN:T90TEST04D' $s -Actor engine }
Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @('# Contacts: WREN SIGNS PTE. LTD.', '', '## WhatsApp contacts', '', '1. +65 9000 0041, director''s own mobile (published)', '2. +65 9000 0042, the company''s WhatsApp button (published)')
Set-Content (Join-Path $d 'text-pack.md') -Encoding utf8 -Value @('# Wren Signs: first-contact text pack', '', '## Cold WhatsApp', '', '### WhatsApp 1 (to +65 9000 0041)', '', '#### Message 1', '', 'Hi, this is Test Sender from an accounting firm. I understand you make signs for many shops.', '', '#### Message 2', '', 'Would a 30-minute chat on job costing be useful?', '', '### WhatsApp 2 (to +65 9000 0042)', '', '#### Message 1', '', 'Hello, Test Sender here. Your team runs many short signage jobs, each with its own supplier bills.', '', '#### Message 2', '', 'Shall I share how we track cost per job?')
Approve-Outbox $w 'UEN:T90TEST04D' 'wren-signs-t90test04d' @{
    'whatsapp.txt'    = @('To: +65 9000 0041', '', 'Hi, this is Test Sender from an accounting firm. I understand you make signs for many shops.')
    'whatsapp-2.txt'  = @('To: +65 9000 0041', '', 'Would a 30-minute chat on job costing be useful?')
    'whatsapp2.txt'   = @('To: +65 9000 0042', '', 'Hello, Test Sender here. Your team runs many short signage jobs, each with its own supplier bills.')
    'whatsapp2-2.txt' = @('To: +65 9000 0042', '', 'Shall I share how we track cost per job?')
}
# -FullDay: Zephyra's email is queued for tomorrow and 54 other emails are pinned three days from today, so that day is full.
if ($FullDay) {
    $day = (Get-Date).Date.AddDays(3).ToString('yyyy-MM-ddT10:00:00')
    $rows = @([pscustomobject]@{ key = 'UEN:T90TEST01A'; folder = 'zephyra-builders-t90test01a'; channel = 'email'; file = 'email.txt'; due = (Get-Date).Date.AddDays(1).ToString('yyyy-MM-ddT10:00:00'); note = '' })
    $rows += 1..54 | ForEach-Object { [pscustomobject]@{ key = ('UEN:T90FILL{0:D2}X' -f $_); folder = 'filler'; channel = 'email'; file = 'email.txt'; due = $day; note = 'pinned' } }
    $rows | Export-Csv (Join-Path $a 'send-queue.csv') -NoTypeInformation -Encoding utf8
}
"fixture at $Out"
