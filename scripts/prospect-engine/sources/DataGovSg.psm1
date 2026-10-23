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
        # Writes the body straight to $out; a large file (ACRA is about 500 MB) is never held in memory.
        [scriptblock]$FileCaller = { param($u, $out) Invoke-WebRequest -Uri $u -Headers $script:Headers -TimeoutSec 7200 -OutFile $out },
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
    $tmp = Join-Path $OutDir 'download.tmp'
    try {
        $null = Invoke-DataGovCall $url { param($u) & $FileCaller $u $tmp } $PauseSeconds
        $header = Get-Content -LiteralPath $tmp -TotalCount 1 -Encoding utf8
        if ($header -notmatch ',') { throw "The download for $DatasetId is not a CSV (first line: '$header')." }
        $hash = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLowerInvariant()

        $latest = Get-ChildItem -LiteralPath $OutDir -Filter '*.sha256' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
        if ($latest -and (Get-Content -LiteralPath $latest.FullName -Raw).Trim() -eq $hash) {
            # Unchanged: keep the old file, but re-stamp its marker so the last refresh date moves.
            $latest.LastWriteTime = Get-Date
            return [pscustomobject]@{ Changed = $false; Path = $latest.FullName -replace '\.sha256$', '.csv'; Hash = $hash }
        }

        $stamp = (Get-Date).ToString('yyyy-MM-dd')
        $path = Join-Path $OutDir "$stamp.csv"
        Move-Item -LiteralPath $tmp -Destination $path -Force
        Set-Content -LiteralPath (Join-Path $OutDir "$stamp.sha256") -Value $hash -Encoding ascii
        Set-Content -LiteralPath "$path.licence.txt" -Encoding utf8 -Value "Contains information from $DatasetName accessed on $stamp from data.gov.sg, made available under the terms of the Singapore Open Data Licence version 1.0 (https://data.gov.sg/open-data-licence)."
        [pscustomobject]@{ Changed = $true; Path = $path; Hash = $hash }
    }
    finally { Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue }
}

Export-ModuleMember -Function Save-DataGovDataset, Invoke-DataGovCall
