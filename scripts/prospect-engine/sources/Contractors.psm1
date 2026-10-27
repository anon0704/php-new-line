# Reads the contractor datasets (BCA registered contractors, BCA licensed
# builders, HDB renovation contractors) into evidence rows. Column names vary
# between datasets, so each field is looked up from a short list of names.

$script:Fields = [ordered]@{
    uen     = @('uen', 'uen_no', 'uen_number')
    name    = @('company_name', 'name_of_company', 'name', 'contractor_name', 'firm_name')
    phone   = @('tel_no', 'telephone', 'contact_no', 'tel', 'phone')
    email   = @('email', 'email_address')
    website = @('website', 'web_site', 'url')
    grade   = @('grade', 'class', 'licence_class', 'license_class')
    detail  = @('workhead', 'workhead_code', 'licence_type', 'license_type')
}

function Get-ColumnMap($FirstRow) {
    # For each field, the file's own column names that can hold it, in preference order.
    $byLower = @{}
    foreach ($p in $FirstRow.PSObject.Properties) { $byLower[$p.Name.Trim().ToLowerInvariant()] = $p.Name }
    $map = @{}
    foreach ($k in $script:Fields.Keys) { $map[$k] = @($script:Fields[$k] | Where-Object { $byLower.ContainsKey($_) } | ForEach-Object { $byLower[$_] }) }
    $map
}

function Get-Field($Row, [string[]]$Columns) {
    foreach ($c in $Columns) { $v = "$($Row.$c)".Trim(); if ($v) { return $v } }
    ''
}

function Save-ContractorsRaw {
    # Downloads each data.gov.sg dataset named in the lane's sources (name=dataset id).
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Settings)
    Import-Module (Join-Path $PSScriptRoot 'DataGovSg.psm1') -Force
    foreach ($entry in $Settings.sources) {
        $name, $id = $entry -split '=', 2
        Save-DataGovDataset -DatasetId $id.Trim() -DatasetName $name.Trim() -OutDir (Join-Path $LaneDir "raw/$($name.Trim())") | Out-Null
    }
}

function Get-ContractorsEvidence {
    # One evidence row per dataset record, from the newest raw file of each source.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Settings)
    foreach ($entry in $Settings.sources) {
        $source = ($entry -split '=')[0].Trim()
        $raw = Join-Path $LaneDir "raw/$source"
        $file = Get-ChildItem -LiteralPath $raw -Filter '*.csv' -ErrorAction SilentlyContinue | Sort-Object Name | Select-Object -Last 1
        if (-not $file) { Write-Warning "No downloaded file for source '$source' in $raw."; continue }
        $licence = if (Test-Path "$($file.FullName).licence.txt") { (Get-Content "$($file.FullName).licence.txt" -Raw).Trim() } else { '' }
        $map = $null; $detailLabel = ''
        foreach ($row in Import-Csv -LiteralPath $file.FullName) {
            if (-not $map) { $map = Get-ColumnMap $row; $detailLabel = if (@($map.detail) -match 'workhead') { 'fact Workheads: ' } else { '' } }
            $f = @{}
            foreach ($k in $script:Fields.Keys) { $f[$k] = Get-Field $row $map[$k] }
            if (-not $f.uen -and -not $f.name) { continue }
            [pscustomobject]@{
                uen       = $f.uen.ToUpperInvariant()
                name      = $f.name
                source    = $source
                record_id = "$source|$($f.uen)|$($f.name)|$($f.detail)|$($f.grade)"
                phone     = ($f.phone -replace '\s', '')
                website   = if ($f.website) { $f.website } elseif ($f.email -match '@([\w.-]+)$' -and $Matches[1] -notmatch '^(gmail|yahoo|hotmail|outlook|live|singnet|icloud)\.') { $Matches[1] } else { '' }
                grade     = $f.grade
                # Facts later stages need, kept in the detail so no one re-reads the raw file: "fact Workheads: CW01; fact Registry email: a@b".
                detail    = (@(if ($f.detail) { "$detailLabel$($f.detail)" }) + @(if ($f.email) { "fact Registry email: $($f.email)" })) -join '; '
                captured  = $file.BaseName
                licence   = $licence
            }
        }
    }
}

Export-ModuleMember -Function Save-ContractorsRaw, Get-ContractorsEvidence
