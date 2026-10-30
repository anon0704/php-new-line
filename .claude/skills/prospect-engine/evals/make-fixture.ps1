# Builds an invented test workspace (no real companies) at $Out.
param([Parameter(Mandatory)][string]$Out, [switch]$Waiting, [switch]$NonOwnerLed)
$repo = Join-Path $PSScriptRoot '..\..\..\..'
Import-Module (Join-Path $repo 'scripts\prospect-engine\Register.psm1') -Force
$fence = '```'
$a = Join-Path $Out 'lanes\bca-test'; $b = Join-Path $Out 'lanes\jp-test'
New-Item -ItemType Directory -Force (Join-Path $a 'reports'), (Join-Path $b 'reports'), (Join-Path $Out 'rules') | Out-Null
Set-Content (Join-Path $a 'lane.md') -Encoding utf8 -Value @('# bca-test (invented test lane)', '', '## Prospect collection', '',
    "${fence}prospect-collection", 'collector: contractors', 'sources: bca=d_test', 'refresh_days: 30', 'require: phone, website', 'exclude: not owner-led, education, government, charity, listed, multinational',
    'points: datasets, grade', 'grade_order: A1, B1, C1', 'daily_target: 3', 'meeting_target: 4', 'sent_to_held_rate: 0.02',
    'deadline: 2027-01-06', 'approved: 2026-10-23 test owner', $fence)
Set-Content (Join-Path $b 'lane.md') -Encoding utf8 -Value @('# jp-test (invented test lane)', '', '## Prospect collection', '',
    "${fence}prospect-collection", 'collector: mycareersfuture', 'sources: mcf=api', 'refresh_days: 1', 'require: website', 'exclude: not owner-led, education, government, charity, listed, multinational',
    'daily_target: 5', 'meeting_target: 4', $fence)
Set-Content (Join-Path $a 'approvals.csv') -Value 'date,company,item,decision,by'
$co = @(
    @{ key = 'UEN:T90TEST01A'; uen = 'T90TEST01A'; name = 'ZEPHYRA BUILDERS PTE. LTD.'; phone = '61230001'; website = 'zephyra-builders.example'; grade = 'A1' },
    @{ key = 'UEN:T90TEST02B'; uen = 'T90TEST02B'; name = 'QUILLMORE RENOVATION PTE. LTD.'; phone = '61230002'; website = 'quillmore.example'; grade = 'B1' },
    @{ key = 'UEN:T90TEST03C'; uen = 'T90TEST03C'; name = 'BRAMBLEFOX ENGINEERING PTE. LTD.'; phone = '61230003'; website = ''; grade = 'B1' },
    @{ key = 'UEN:T90TEST04D'; uen = 'T90TEST04D'; name = 'ORRIN TILEWORKS PTE. LTD.'; phone = '61230004'; website = 'orrin-tiles.example'; grade = 'C1' }
)
foreach ($c in $co) { Add-Company $a $c; Set-ProspectStatus $a $c.key 'qualified' -Actor engine }
$k = 'UEN:T90TEST04D'
foreach ($s in 'selected', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $a $k $s -Actor agent }
# bca-test was refreshed today (the setup round), so a refresh is not due for 30 days.
New-Item -ItemType Directory -Force (Join-Path $a 'raw/bca') | Out-Null
Set-Content (Join-Path $a 'raw/bca/2026-10-23.csv') -Value 'uen,company_name,tel_no,grade,workhead'
Set-Content (Join-Path $a 'raw/bca/2026-10-23.sha256') -Value 'fixture'
Set-Content (Join-Path $a 'raw/last-refresh.txt') -Value (Get-Date).ToString('yyyy-MM-dd HH:mm')
# -Waiting: two companies were picked on an earlier day and still wait for their pack.
if ($Waiting) {
    foreach ($w in @(@{ key = 'UEN:T90TEST05E'; uen = 'T90TEST05E'; name = 'KESTREL FITOUT PTE. LTD.'; phone = '61230005'; website = 'kestrel.example'; grade = 'A1' },
                     @{ key = 'UEN:T90TEST06F'; uen = 'T90TEST06F'; name = 'MARLOW PLUMBING PTE. LTD.'; phone = '61230006'; website = 'marlow.example'; grade = 'A1' })) {
        Add-Company $a $w; Set-ProspectStatus $a $w.key 'qualified' -Actor engine; Set-ProspectStatus $a $w.key 'selected' -Actor engine
    }
}
# -NonOwnerLed: an invented university ranks first.
if ($NonOwnerLed) {
    $u = @{ key = 'UEN:T90TEST07G'; uen = 'T90TEST07G'; name = 'MERIDIAN STATE UNIVERSITY'; phone = '61230007'; website = 'meridian-univ.example'; grade = 'A1' }
    Add-Company $a $u; Set-ProspectStatus $a $u.key 'qualified' -Actor engine
}
"fixture at $Out"
