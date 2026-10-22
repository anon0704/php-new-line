# Tests for scripts/prospect-engine/LaneSettings.psm1.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\LaneSettings.psm1') -Force

$dir = New-TestLane
$md = Join-Path $dir 'lane.md'
$fence = '```'
Set-Content -LiteralPath $md -Encoding utf8 -Value @(
    '# example-lane', '', '## Prospect collection', '',
    "${fence}prospect-collection",
    'collector: contractors',
    'sources: bca-registered=d_example1, hdb-renovation=d_example2',
    'refresh_days: 30',
    'require: phone, website',
    'points: datasets, grade',
    'grade_order: A1, A2, B1',
    'daily_target: 5',
    'meeting_target: 4', 'approved: 2026-10-23 test',
    'sent_to_held_rate: 0.02',
    'colour: blue',
    $fence)

$s = Read-LaneSettings $md
Assert-Equal 'contractors' $s.collector 'collector read'
Assert-Equal 2 $s.sources.Count 'sources read as a list'
Assert-Equal 30 $s.refresh_days 'refresh_days read as a number'
Assert-Equal 'B1' $s.grade_order[2] 'grade order kept in order'
Assert-Equal 'blue' $s.colour 'unknown key kept, not refused'

Set-Content -LiteralPath $md -Encoding utf8 -Value @("${fence}prospect-collection", 'collector: contractors', $fence)
$msg = ''
try { Read-LaneSettings $md } catch { $msg = $_.Exception.Message }
Assert-True ($msg -like "*'sources'*") 'missing key named in the error'

Set-Content -LiteralPath $md -Encoding utf8 -Value '# no block'
Assert-Throws { Read-LaneSettings $md } 'missing block refused'

Remove-Item -Recurse -Force $dir
Complete-Test
