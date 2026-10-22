# Tests for scripts/prospect-engine/sources/DataGovSg.psm1. The network is replaced by script blocks.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\sources\DataGovSg.psm1') -Force

$dir = New-TestLane
$json = { param($u) if ($u -like '*poll-download') { [pscustomobject]@{ data = [pscustomobject]@{ url = 'https://example.invalid/file.csv' } } } else { [pscustomobject]@{} } }
$file = { param($u) "uen,name`nT00TEST1A,EXAMPLE BUILDERS PTE. LTD.`n" }

$r1 = Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir -JsonCaller $json -FileCaller $file -PauseSeconds 0
Assert-True $r1.Changed 'first download is saved'
Assert-True (Test-Path "$($r1.Path).licence.txt") 'licence line saved beside the file'
Assert-True ((Get-Content "$($r1.Path).licence.txt" -Raw) -like '*Singapore Open Data Licence*') 'licence line names the licence'

$r2 = Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir -JsonCaller $json -FileCaller $file -PauseSeconds 0
Assert-True (-not $r2.Changed) 'unchanged content is skipped'

$script:calls = 0
$flaky = {
    param($u)
    $script:calls++
    if ($script:calls -eq 1) {
        $resp = [Net.Http.HttpResponseMessage]::new([Net.HttpStatusCode]429)
        throw [Microsoft.PowerShell.Commands.HttpResponseException]::new('rate limited', $resp)
    }
    'ok'
}
Assert-Equal 'ok' (Invoke-DataGovCall 'https://example.invalid' $flaky 0) 'a 429 is retried'

$fail = { param($u) throw 'network down' }
Assert-Throws { Invoke-DataGovCall 'https://example.invalid' $fail 0 } 'other errors are not retried'

Remove-Item -Recurse -Force $dir
Complete-Test
