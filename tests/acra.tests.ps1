# Tests for scripts/prospect-engine/Acra.psm1, on invented entities.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Acra.psm1') -Force

$dir = New-TestLane
$src = Join-Path $dir 'acra.csv'
Set-Content -LiteralPath $src -Encoding utf8 -Value @(
    'uen,entity_name,uen_status_desc',
    'T00TEST1A,EXAMPLE BUILDERS PTE. LTD.,Registered',
    'T00TEST2B,OLD EXAMPLE PTE LTD,Deregistered',
    'T00TEST3C,TWIN NAME PTE. LTD.,Registered',
    'T00TEST4D,"TWIN NAME PRIVATE LIMITED",Registered')
$cache = Join-Path $dir 'acra-live.csv'
Assert-Equal 3 (Update-AcraCache -SourceCsv $src -CachePath $cache) 'only live entities kept'
$ix = Import-AcraIndex $cache

Assert-True (Test-AcraLive $ix 'T00TEST1A') 'live UEN found'
Assert-True (-not (Test-AcraLive $ix 'T00TEST2B')) 'deregistered UEN not live'
Assert-True (-not (Test-AcraLive $ix 'T00NONE00')) 'unknown UEN not live'
Assert-Equal 'T00TEST1A' @(Find-AcraUen $ix 'Example Builders Pte Ltd')[0] 'exact cleaned name gives one UEN'
Assert-Equal 0 @(Find-AcraUen $ix 'Nobody Pte Ltd').Count 'unknown name gives none'
Assert-Equal 2 @(Find-AcraUen $ix 'Twin Name Pte. Ltd.').Count 'shared name gives several'
Assert-Equal 'EXAMPLE CO PTE LTD' (ConvertTo-CleanName 'Example Company Private Limited') 'suffixes written one way'

Set-Content -LiteralPath $src -Encoding utf8 -Value @('"uen","entity_name","uen_status_desc"', '"T00TEST9Z","QUOTED, NAME PTE. LTD.","Registered"')
Assert-Equal 1 (Update-AcraCache -SourceCsv $src -CachePath $cache) 'quoted header and a comma inside a name are read'
Set-Content -LiteralPath $src -Encoding utf8 -Value 'id,label'
Assert-Throws { Update-AcraCache -SourceCsv $src -CachePath $cache } 'missing columns refused'

Remove-Item -Recurse -Force $dir
Complete-Test
