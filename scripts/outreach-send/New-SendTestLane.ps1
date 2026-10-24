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
$d = Join-Path $lane 'prospects/send-test-company'
New-Item -ItemType Directory -Force $d, (Join-Path $lane 'reports') | Out-Null

Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value @(
    '# send-test (test lane: every channel goes to the owner''s own test routes)', '',
    'First-contact pack: email, WhatsApp, LinkedIn note, job-portal PDF and the image.', '',
    "reply_owner: $ReplyOwner")
Add-Company $lane @{ key = $key; name = $name }
foreach ($s in 'qualified', 'selected', 'pack-ready') { Set-ProspectStatus $lane $key $s -Actor engine }

Set-Content (Join-Path $d 'contacts.md') -Encoding utf8 -Value @(
    "# Contacts: $name", '', "- Email: $Email", "- Mobile: $Mobile", "- LinkedIn: $LinkedIn", "- Portal: $PortalUrl")
Set-Content (Join-Path $d 'email.md') -Encoding utf8 -Value @(
    '# First outreach email (TEST)', '', 'Subject: TEST ONLY - outreach send test', '',
    'This is a test of the outreach send. Please ignore.')
Set-Content (Join-Path $d 'whatsapp.md') -Encoding utf8 -Value @('# First cold WhatsApp (TEST)', '', 'TEST ONLY: outreach send test. Please ignore.')
Set-Content (Join-Path $d 'linkedin.md') -Encoding utf8 -Value @('# LinkedIn connection note (TEST)', '', 'TEST ONLY: outreach send test. Please ignore.')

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

# A one-page PDF for the job portal, written by hand (no extra software). Each array breaks its line so
# Test-Sendable does not read it as a [placeholder].
$text = 'BT /F1 14 Tf 72 720 Td (TEST ONLY - CV for the outreach send test) Tj 0 -24 Td (Send Test Company. Please ignore.) Tj ET'
$objs = @(
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R
] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792
] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    "<< /Length $($text.Length) >>`nstream`n$text`nendstream",
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>')
$sb = [Text.StringBuilder]::new("%PDF-1.4`n"); $offsets = @()
for ($i = 0; $i -lt $objs.Count; $i++) { $offsets += $sb.Length; [void]$sb.Append("$($i + 1) 0 obj`n$($objs[$i])`nendobj`n") }
$xref = $sb.Length
[void]$sb.Append("xref`n0 $($objs.Count + 1)`n0000000000 65535 f `n")
foreach ($o in $offsets) { [void]$sb.Append(('{0:D10} 00000 n `n' -f $o)) }
[void]$sb.Append("trailer`n<< /Size $($objs.Count + 1) /Root 1 0 R >>`nstartxref`n$xref`n%%EOF`n")
[IO.File]::WriteAllText((Join-Path $d 'portal-cv.pdf'), $sb.ToString(), [Text.Encoding]::ASCII)

"Test lane created: $lane"
