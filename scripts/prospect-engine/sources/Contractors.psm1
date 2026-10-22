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

function Get-Field($Row, [string[]]$Names) {
    foreach ($n in $Names) {
        $p = $Row.PSObject.Properties | Where-Object { $_.Name.Trim().ToLowerInvariant() -eq $n } | Select-Object -First 1
        if ($p -and "$($p.Value)".Trim()) { return "$($p.Value)".Trim() }
    }
    ''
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
        foreach ($row in Import-Csv -LiteralPath $file.FullName) {
            $f = @{}
            foreach ($k in $script:Fields.Keys) { $f[$k] = Get-Field $row $script:Fields[$k] }
            if (-not $f.uen -and -not $f.name) { continue }
            [pscustomobject]@{
                uen       = $f.uen.ToUpperInvariant()
                name      = $f.name
                source    = $source
                record_id = "$source|$($f.uen)|$($f.name)|$($f.detail)"
                phone     = ($f.phone -replace '\s', '')
                website   = if ($f.website) { $f.website } elseif ($f.email -match '@([\w.-]+)$' -and $Matches[1] -notmatch '^(gmail|yahoo|hotmail|outlook|live|singnet|icloud)\.') { $Matches[1] } else { '' }
                grade     = $f.grade
                detail    = $f.detail
                captured  = $file.BaseName
                licence   = $licence
            }
        }
    }
}

Export-ModuleMember -Function Get-ContractorsEvidence
