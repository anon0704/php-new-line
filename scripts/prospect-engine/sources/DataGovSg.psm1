# Downloads one data.gov.sg dataset as CSV into a raw folder, keeps the
# file unchanged with its hash and licence line, and skips a download whose
# content has not changed. No API key is needed; calls pause and back off on 429.

$script:Base = 'https://api-open.data.gov.sg/v1/public/api/datasets'
$script:Headers = @{ 'User-Agent' = 'php-prospect-engine' }

function Invoke-DataGovCall {
    # One HTTP call with backoff on rate limiting. $Caller is replaceable in tests.
    param([string]$Uri, [scriptblock]$Caller, [int]$PauseSeconds = 5, [int]$Tries = 4)
    for ($i = 1; $i -le $Tries; $i++) {
        try { return & $Caller $Uri }
        catch {
            $code = $_.Exception.Response.StatusCode.value__
            if (-not ($code -eq 429 -or $code -ge 500) -or $i -eq $Tries) { throw }
            Start-Sleep -Seconds ($PauseSeconds * $i)
        }
    }
}

function Save-DataGovDataset {
    param(
        [Parameter(Mandatory)][string]$DatasetId,
        [Parameter(Mandatory)][string]$DatasetName,
        [Parameter(Mandatory)][string]$OutDir,
        [scriptblock]$JsonCaller = { param($u) Invoke-RestMethod -Uri $u -Headers $script:Headers -TimeoutSec 60 },
        [scriptblock]$FileCaller = { param($u) (Invoke-WebRequest -Uri $u -Headers $script:Headers -TimeoutSec 300).Content },
        [int]$PauseSeconds = 5
    )
    New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
    $null = Invoke-DataGovCall "$script:Base/$DatasetId/initiate-download" $JsonCaller $PauseSeconds
    $url = $null
    for ($i = 0; $i -lt 20 -and -not $url; $i++) {
        Start-Sleep -Seconds $PauseSeconds
        $poll = Invoke-DataGovCall "$script:Base/$DatasetId/poll-download" $JsonCaller $PauseSeconds
        $url = $poll.data.url
    }
    if (-not $url) { throw "data.gov.sg did not return a download link for $DatasetId." }
    $content = Invoke-DataGovCall $url $FileCaller $PauseSeconds
    # The call helper unrolls a byte[] body into object[] of bytes; put it back together.
    if ($content -is [array] -and $content.Count -gt 0 -and $content[0] -is [byte]) { $content = [byte[]]$content }
    if ($content -is [byte[]]) { $content = [Text.Encoding]::UTF8.GetString($content) }
    $hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes($content))).ToLowerInvariant()

    $latest = Get-ChildItem -LiteralPath $OutDir -Filter '*.sha256' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    if ($latest -and (Get-Content -LiteralPath $latest.FullName -Raw).Trim() -eq $hash) {
        return [pscustomobject]@{ Changed = $false; Path = $latest.FullName -replace '\.sha256$', '.csv'; Hash = $hash }
    }
    $stamp = (Get-Date).ToString('yyyy-MM-dd')
    $path = Join-Path $OutDir "$stamp.csv"
    Set-Content -LiteralPath $path -Value $content -Encoding utf8 -NoNewline
    Set-Content -LiteralPath (Join-Path $OutDir "$stamp.sha256") -Value $hash -Encoding ascii
    Set-Content -LiteralPath "$path.licence.txt" -Encoding utf8 -Value "Contains information from $DatasetName accessed on $stamp from data.gov.sg, made available under the terms of the Singapore Open Data Licence version 1.0 (https://data.gov.sg/open-data-licence)."
    [pscustomobject]@{ Changed = $true; Path = $path; Hash = $hash }
}

Export-ModuleMember -Function Save-DataGovDataset, Invoke-DataGovCall
