# Creates <WorkspaceDir>/lanes/send-test/ with one invented company whose routes are the owner's own test routes,
# for an end-to-end test of every channel. The routes come only from the parameters; none is kept in the repo.
param(
    [string]$WorkspaceDir,
    [Parameter(Mandatory)][string]$Email, [Parameter(Mandatory)][string]$Mobile,
    [Parameter(Mandatory)][string]$LinkedIn, [Parameter(Mandatory)][string]$PortalUrl,
    [Parameter(Mandatory)][string]$ReplyOwner
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }

$lane = Join-Path $WorkspaceDir 'lanes/send-test'
if (Test-Path -LiteralPath $lane) { throw "Lane already exists: $lane (not overwritten)." }
$key = 'TEST:SEND-TEST-1'; $name = 'SEND TEST COMPANY (TEST ONLY)'
$d = Join-Path $lane "prospects/$(Get-ProspectSlug ([pscustomobject]@{ key = $key; name = $name }))"
New-Item -ItemType Directory -Force $d, (Join-Path $d 'outbox'), (Join-Path $lane 'reports') | Out-Null

Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    '# send-test (test lane: every channel goes to the owner''s own test routes)', '',
    'First-contact pack: email, WhatsApp, LinkedIn note, job-portal PDF and the image.', '',
    "reply_owner: $ReplyOwner")
Add-Company $lane @{ key = $key; name = $name }
Set-HookArm $lane $key | Out-Null   # the lane's only company: A
foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $key $s -Actor engine }

Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @(
    "# Contacts: $name", '', "- Email: $Email", "- Mobile: $Mobile", "- LinkedIn: $LinkedIn", "- Portal: $PortalUrl")
Set-Content (Join-Path $d 'email.md') -Encoding utf8 -Value @(
    '# First outreach email (TEST)', '', 'Subject: TEST ONLY - outreach send test', '',
    'This is a test of the outreach send. Please ignore.')
Set-Content (Join-Path $d 'whatsapp.md') -Encoding utf8 -Value @('# First cold WhatsApp (TEST)', '', 'TEST ONLY: outreach send test. Please ignore.')
Set-Content (Join-Path $d 'outbox/linkedin-note-1.txt') -Encoding utf8 -Value @("To: $LinkedIn", '', 'TEST ONLY: outreach send test. Please ignore.')

function Get-Crc32([byte[]]$Bytes) {
    [long]$c = 0xFFFFFFFFL
    foreach ($b in $Bytes) {
        $c = $c -bxor $b
        for ($k = 0; $k -lt 8; $k++) { $c = if ($c -band 1) { ($c -shr 1) -bxor 0xEDB88320L } else { $c -shr 1 } }
    }
    $c -bxor 0xFFFFFFFFL
}
function Get-PngChunk([string]$Type, [byte[]]$Data) {
    $td = [Text.Encoding]::ASCII.GetBytes($Type) + $Data
    $len = [BitConverter]::GetBytes([uint32]$Data.Length); [Array]::Reverse($len)
    $crc = [BitConverter]::GetBytes([uint32](Get-Crc32 $td)); [Array]::Reverse($crc)
    $len + $td + $crc
}
# A 32x32 solid PNG image, written byte by byte.
$w = 32
$ihdr = [byte[]](0, 0, 0, $w, 0, 0, 0, $w, 8, 2, 0, 0, 0)
$raw = New-Object Collections.Generic.List[byte]
for ($y = 0; $y -lt $w; $y++) { $raw.Add(0); for ($x = 0; $x -lt $w; $x++) { $raw.AddRange([byte[]](200, 30, 30)) } }
$ms = New-Object IO.MemoryStream
$z = New-Object IO.Compression.ZLibStream($ms, [IO.Compression.CompressionLevel]::Optimal)
$z.Write($raw.ToArray(), 0, $raw.Count); $z.Dispose()
$png = [byte[]](137, 80, 78, 71, 13, 10, 26, 10) + (Get-PngChunk 'IHDR' $ihdr) + (Get-PngChunk 'IDAT' $ms.ToArray()) + (Get-PngChunk 'IEND' @())
[IO.File]::WriteAllBytes((Join-Path $d 'image.png'), $png)

# The job-portal CV: a small HTML page printed to PDF by Microsoft Edge, so portal virus scanners accept it.
$html = Join-Path $d 'portal-cv.html'; $pdf = Join-Path $d 'portal-cv.pdf'
Set-Content $html -Encoding utf8 -Value '<!doctype html><html><head><meta charset="utf-8"><title>CV</title></head><body style="font-family:Arial;margin:48px"><h1>TEST ONLY - CV for the outreach send test</h1><p>Send Test Company. Please ignore.</p></body></html>'
$edge = Get-ChildItem "${env:ProgramFiles(x86)}/Microsoft/Edge/Application/msedge.exe", "$env:ProgramFiles/Microsoft/Edge/Application/msedge.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $edge) { throw 'Microsoft Edge (msedge.exe) not found; it is needed to make portal-cv.pdf.' }
$profileDir = Join-Path ([IO.Path]::GetTempPath()) "send-test-edge-$([guid]::NewGuid().ToString('N'))"
Start-Process -FilePath $edge.FullName -Wait -WindowStyle Hidden -ArgumentList '--headless', '--disable-gpu', '--no-pdf-header-footer', "--user-data-dir=`"$profileDir`"", "--print-to-pdf=`"$pdf`"", ([Uri]$html).AbsoluteUri
if (-not (Test-Path -LiteralPath $pdf)) { throw "Edge did not write $pdf." }
Remove-Item -LiteralPath $html, $profileDir -Recurse -Force -ErrorAction SilentlyContinue

"Test lane created: $lane"
