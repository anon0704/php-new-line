# Collects job ads from the MyCareersFuture public search API for the lane's
# search terms, at most once a day and at a low rate, and turns each ad into
# an evidence row. The company is the hiring employer; an ad posted by an
# agency without a named employer has no company and becomes unresolved.

Import-Module (Join-Path $PSScriptRoot 'DataGovSg.psm1') -Force   # for Invoke-DataGovCall
$script:Api = 'https://api.mycareersfuture.gov.sg/v2'
$script:Headers = @{ 'User-Agent' = 'php-prospect-engine' }

function Save-MycareersfutureRaw {
    param(
        [Parameter(Mandatory)][string]$LaneDir,
        [Parameter(Mandatory)]$Settings,
        [scriptblock]$Caller = { param($u, $body) Invoke-DataGovCall $u { param($x) if ($body) { Invoke-RestMethod -Uri $x -Method Post -Body $body -ContentType 'application/json' -Headers $script:Headers -TimeoutSec 60 } else { Invoke-RestMethod -Uri $x -Headers $script:Headers -TimeoutSec 60 } } 5 }, # retries 429 and server errors
        [int]$PauseSeconds = 2,
        [int]$MaxPages = 5
    )
    $source = (@($Settings.sources)[0] -split '=')[0].Trim()
    $dir = Join-Path $LaneDir "raw/$source"
    New-Item -ItemType Directory -Force $dir | Out-Null
    $path = Join-Path $dir ((Get-Date).ToString('yyyy-MM-dd') + '.json')
    if (Test-Path $path) { return $path }   # once a day
    $jobs = @{}
    foreach ($term in $Settings.search_terms) {
        for ($page = 0; $page -lt $MaxPages; $page++) {
            $res = @((& $Caller "$($script:Api)/search?limit=100&page=$page" (@{ search = $term; sortBy = @('new_posting_date') } | ConvertTo-Json -Compress)).results)
            foreach ($j in $res) { if ($j.uuid) { $jobs[$j.uuid] = $j } }
            Start-Sleep -Seconds $PauseSeconds
            if ($res.Count -lt 100) { break }
        }
    }
    $cache = Join-Path $LaneDir "raw/$source-companies.json"
    $companies = @{}
    try { (Get-Content -LiteralPath $cache -Raw -EA Stop | ConvertFrom-Json).PSObject.Properties | Where-Object { $_.Value.uen } | ForEach-Object { $companies[$_.Name] = $_.Value } } catch { }
    foreach ($j in $jobs.Values) { foreach ($f in 'hiringCompany', 'postedCompany') { $uen = "$($j.$f.uen)".Trim()
            if (-not $uen) { continue }
            if (-not $companies.ContainsKey($uen)) { try { $c = & $Caller "$($script:Api)/companies/$uen"; Start-Sleep -Milliseconds (250 * $PauseSeconds); if (-not $c.uen) { continue }; $companies[$uen] = $c } catch { Write-Warning "Company $uen not read: $_"; continue } }
            $j.$f = $companies[$uen] } }
    ConvertTo-Json -InputObject $companies -Depth 8 | Set-Content -LiteralPath "$cache.tmp" -Encoding utf8
    Move-Item -LiteralPath "$cache.tmp" -Destination $cache -Force
    # Written whole and then renamed, so a failed run leaves no file and can be retried the same day.
    ConvertTo-Json -InputObject @($jobs.Values) -Depth 12 | Set-Content -LiteralPath "$path.tmp" -Encoding utf8
    Move-Item -LiteralPath "$path.tmp" -Destination $path -Force
    $path
}

function Get-MycareersfutureEvidence {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Settings)
    $source = (@($Settings.sources)[0] -split '=')[0].Trim()
    $file = Get-ChildItem -LiteralPath (Join-Path $LaneDir "raw/$source") -Filter '*.json' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
    if (-not $file) { Write-Warning "No downloaded ads for '$source'."; return }
    foreach ($j in (Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json)) {
        if (@($Settings.exclude_titles | Where-Object { $_ -and "$($j.title)" -match "\b$([regex]::Escape($_))" }).Count) { continue }
        $hiring = $j.hiringCompany
        $poster = $j.postedCompany
        $onBehalf = [bool]$j.metadata.isPostedOnBehalf
        $employer = if ($hiring -and $hiring.name) { $hiring } elseif (-not $onBehalf) { $poster } else { $null }
        [pscustomobject]@{
            uen       = if ($employer) { "$($employer.uen)".Trim().ToUpperInvariant() } else { '' }
            name      = if ($employer) { "$($employer.name)".Trim() } else { '' }
            source    = $source
            record_id = "$source|$($j.uuid)"
            phone     = ''
            website   = if ($employer) { "$($employer.companyUrl)".Trim() } else { '' }
            staff     = if ($employer) { "$($employer.employeeCount)" } else { '' }
            agency    = if ($employer -eq $poster -and "$($poster.ssicCode2020)" -like '78*') { 'yes' } else { '' }
            grade     = ''
            detail    = "$($j.title)"
            posted_by = "$($poster.name)"
            captured  = "$($j.metadata.newPostingDate)".Substring(0, [Math]::Min(10, "$($j.metadata.newPostingDate)".Length))
            licence   = ''
        }
    }
}

Export-ModuleMember -Function Save-MycareersfutureRaw, Get-MycareersfutureEvidence
