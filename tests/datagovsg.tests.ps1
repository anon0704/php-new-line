# Tests for scripts/prospect-engine/sources/DataGovSg.psm1. The network is replaced by script blocks.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\sources\DataGovSg.psm1') -Force

$dir = New-TestLane
$json = { param($u) if ($u -like '*poll-download') { [pscustomobject]@{ data = [pscustomobject]@{ url = 'https://example.invalid/file.csv' } } } else { [pscustomobject]@{} } }
$file = { param($u, $out) Set-Content -LiteralPath $out -Value "uen,name`nT00TEST1A,EXAMPLE BUILDERS PTE. LTD.`n" -NoNewline }

$r1 = Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir -JsonCaller $json -FileCaller $file -PauseSeconds 0
Assert-True $r1.Changed 'first download is saved'
Assert-True (Test-Path "$($r1.Path).licence.txt") 'licence line saved beside the file'
Assert-True ((Get-Content "$($r1.Path).licence.txt" -Raw) -like '*Singapore Open Data Licence*') 'licence line names the licence'

$r2 = Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir -JsonCaller $json -FileCaller $file -PauseSeconds 0
Assert-True (-not $r2.Changed) 'unchanged content is skipped'
Assert-Equal 1 @(Get-ChildItem $dir -Filter '*.csv').Count 'an unchanged download leaves no extra file'

# The body is saved as the server's bytes, straight to disk.
$bytesFile = { param($u, $out) [IO.File]::WriteAllBytes($out, [Text.Encoding]::UTF8.GetBytes("uen,name`nT00TEST2B,BYTE BUILDERS PTE. LTD.`n")) }
$dir2 = New-TestLane
$r3 = Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir2 -JsonCaller $json -FileCaller $bytesFile -PauseSeconds 0
Assert-Equal 'uen,name' (Get-Content $r3.Path -TotalCount 1) 'a download is saved as its CSV text'

# A body that is not a CSV (for example digits, one per line) is refused at once and leaves no file.
$badFile = { param($u, $out) Set-Content -LiteralPath $out -Value @('117', '101', '110') }
$dir3 = New-TestLane
Assert-Throws { Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir3 -JsonCaller $json -FileCaller $badFile -PauseSeconds 0 } 'a non-CSV download is refused'
Assert-Equal 0 @(Get-ChildItem $dir3 -File).Count 'a refused download leaves no file'
$htmlFile = { param($u, $out) Set-Content -LiteralPath $out -Value @('<!DOCTYPE html><html lang="en", dir="ltr">', '</html>') }
Assert-Throws { Save-DataGovDataset -DatasetId 'd_test' -DatasetName 'Example Dataset' -OutDir $dir3 -JsonCaller $json -FileCaller $htmlFile -PauseSeconds 0 } 'an HTML error page is refused even with a comma'
Remove-Item -Recurse -Force $dir2, $dir3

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
