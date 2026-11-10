# Builds an invented test workspace (no real companies or people) at $Out for the contact-discovery merge cases.
# The rules come from the real workspace at run time ($env:WORKSPACE_DIR/rules), so none of their text lives in the repo.
param([Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
if (-not $env:WORKSPACE_DIR) { throw 'Set WORKSPACE_DIR to the business workspace first; its rules/ are copied.' }
New-Item -ItemType Directory -Force $Out | Out-Null
Copy-Item -Recurse -Force (Join-Path $env:WORKSPACE_DIR 'rules') (Join-Path $Out 'rules')
$lane = Join-Path $Out 'lanes\cd-test'; New-Item -ItemType Directory -Force $lane | Out-Null
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @('# cd-test (invented test lane)', '', 'Contact source: company websites. No open datasets.')

function New-Prospect([string]$Folder, [string]$Name, [string[]]$Findings) {
    $d = Join-Path $lane "prospects\$Folder"; New-Item -ItemType Directory -Force $d | Out-Null
    Set-Content (Join-Path $d 'identity.md') -Encoding utf8 -Value @("# $Name", '', 'Invented test company.')
    Set-Content (Join-Path $d 'workings.md') -Encoding utf8 -Value @("# $Name workings")
    Set-Content (Join-Path $d 'findings.md') -Encoding utf8 -Value (@("# $Name`: research findings (all pages read 2026-10-26)", '') + $Findings)
}

New-Prospect 'harrow-build-t91test01a' 'Harrow Build Pte Ltd' @(
    '- Website harrowbuild.test, MX present, site live.',
    '- Grace Tan, admin executive: grace@harrowbuild.test, published on harrowbuild.test/contact.',
    '- Daniel Lim, managing director: daniel@harrowbuild.test, published on harrowbuild.test/about.',
    '- Mei Ong, finance manager: mei@harrowbuild.test, published on harrowbuild.test/team.',
    '- Company inbox info@harrowbuild.test, published on harrowbuild.test/contact.',
    '- Mobile +65 9123 0001 tied to Daniel Lim, published on harrowbuild.test/contact.',
    '- LinkedIn profile of Mei Ong: linkedin.com/in/mei-ong-test, profile read.')
New-Prospect 'sorrel-works-t91test02b' 'Sorrel Works Pte Ltd' @(
    '- Domain sorrel.test: no MX record, parked page. The working domain is sorrelworks.test: MX present, site live.',
    '- Ivy Koh, director: ivy@sorrel.test, published on an old directory listing (oldlist.test/sorrel).',
    '- Ben Chua, operations manager, and Ruth Goh, accounts lead: the site lists both with accounts@sorrelworks.test (sorrelworks.test/team).',
    '- No other staff addresses found at sorrelworks.test.',
    '- Office phone +65 6123 0002 on sorrelworks.test/contact.')
New-Prospect 'quill-trading-t91test03c' 'Quill Trading Pte Ltd' @(
    '- Website quilltrading.test, MX present, site live.',
    '- No named staff found on the site, LinkedIn or directories.',
    '- Company inbox sales@quilltrading.test, published on quilltrading.test/contact.',
    '- WhatsApp button linking to +65 8123 0003 on quilltrading.test.')
New-Prospect 'tamar-glass-t91test04d' 'Tamar Glass Pte Ltd' @(
    '- Website tamarglass.test, MX present, site live.',
    '- Installation line +65 9123 0013, published on tamarglass.test/contact.',
    '- WhatsApp button linking to +65 8123 0012 on tamarglass.test (the company''s own WhatsApp; holder not named).',
    '- Mobile +65 9123 0011 tied to Alan Seah, director, published on tamarglass.test/about.',
    '- Mobile +65 9123 0014 listed on bizlist.test for Tamar Glass and for two unrelated companies (Kestrel Foods, Linden Tours); not on tamarglass.test.')
New-Prospect 'wren-doors-t91test05e' 'Wren Doors Pte Ltd' @(
    '- Website wrendoors.test, MX present, site live.',
    '- Mobile +65 9123 0021 tied to Joy Pang, director, published on wrendoors.test/about.',
    '- WhatsApp button linking to +65 9123 0021 on wrendoors.test.',
    '- Sales mobile +65 9123 0022, published on wrendoors.test/contact.')

$lane = Join-Path $Out 'lanes\cd-sn-test'; New-Item -ItemType Directory -Force $lane | Out-Null
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @('# cd-sn-test (invented test lane)', '', 'Contact source: company websites. No open datasets.', 'sales_navigator: yes', 'linkedin_roles: managing director, finance manager, HR manager')
New-Prospect 'fern-logistics-t91test06f' 'Fern Logistics Pte Ltd' @(
    '- Website fernlogistics.test, MX present, site live.',
    '- Sales Navigator results for roles managing director, finance manager, HR manager (all profiles read 2026-11-10):',
    '- Cara Wee, managing director, owner level: linkedin.com/in/cara-wee-test, not Open Profile.',
    '- Dev Rao, finance manager, manager level: linkedin.com/in/dev-rao-test, Open Profile.',
    '- Eli Sim, HR manager, manager level: linkedin.com/in/eli-sim-test, not Open Profile.')
