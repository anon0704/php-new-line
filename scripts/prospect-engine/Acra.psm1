# Answers two questions from the ACRA entities dataset on data.gov.sg: is this
# UEN live, and which live UENs have exactly this (cleaned) name. The full
# download is filtered once to live entities into a small local cache.

$script:UenColumns = @('uen')
$script:NameColumns = @('entity_name', 'name')
$script:StatusColumns = @('uen_status_desc', 'entity_status_description', 'entity_status_desc', 'status')
$script:LiveValues = @('registered', 'live', 'live company', 'existing')

function ConvertTo-CleanName {
    # Upper case, punctuation removed, company suffixes written one way.
    param([string]$Name)
    if (-not $Name) { return '' }
    $n = $Name.ToUpperInvariant() -replace '[^A-Z0-9 ]', ' '
    $n = $n -replace '\bPRIVATE\b', 'PTE' -replace '\bLIMITED\b', 'LTD' -replace '\bCOMPANY\b', 'CO'
    ($n -replace '\s+', ' ').Trim()
}

function Get-Column($Row, [string[]]$Candidates) {
    foreach ($c in $Candidates) { if ($Row.PSObject.Properties[$c]) { return $c } }
    $null
}

function Update-AcraCache {
    param([Parameter(Mandatory)][string[]]$SourceCsv, [Parameter(Mandatory)][string]$CachePath)
    $out = [Collections.Generic.List[object]]::new()
    foreach ($file in $SourceCsv) {
        # Read the header with the CSV parser, so quoted column names are handled.
        $header = [pscustomobject]@{}
        $names = (@((Get-Content -LiteralPath $file -TotalCount 1), 'x') | ConvertFrom-Csv | Select-Object -First 1).PSObject.Properties.Name
        foreach ($h in $names) { $header | Add-Member -NotePropertyName $h.Trim() -NotePropertyValue '' -Force }
        $cols = @{ uen = Get-Column $header $script:UenColumns; name = Get-Column $header $script:NameColumns; status = Get-Column $header $script:StatusColumns }
        if ($cols.Values -contains $null) { throw "ACRA file $file is missing a UEN, name or status column." }
        Import-Csv -LiteralPath $file | ForEach-Object {
            if ($_.($cols.status).Trim().ToLowerInvariant() -in $script:LiveValues) {
                $out.Add([pscustomobject]@{ uen = $_.($cols.uen).Trim(); name = $_.($cols.name).Trim(); clean_name = ConvertTo-CleanName $_.($cols.name) })
            }
        }
    }
    $out | Export-Csv -LiteralPath $CachePath -NoTypeInformation -Encoding utf8
    $out.Count
}

function Import-AcraIndex {
    param([Parameter(Mandatory)][string]$CachePath)
    $byUen = @{}; $byName = @{}
    foreach ($r in Import-Csv -LiteralPath $CachePath) {
        $byUen[$r.uen] = $r.name
        if (-not $byName.ContainsKey($r.clean_name)) { $byName[$r.clean_name] = [Collections.Generic.List[string]]::new() }
        $byName[$r.clean_name].Add($r.uen)
    }
    [pscustomobject]@{ ByUen = $byUen; ByName = $byName }
}

function Test-AcraLive {
    param([Parameter(Mandatory)]$Index, [string]$Uen)
    [bool]($Uen -and $Index.ByUen.ContainsKey($Uen))
}

function Find-AcraUen {
    # Returns every live UEN whose cleaned name equals this one: none, one, or several.
    param([Parameter(Mandatory)]$Index, [string]$Name)
    $key = ConvertTo-CleanName $Name
    if ($key -and $Index.ByName.ContainsKey($key)) { @($Index.ByName[$key]) } else { @() }
}

Export-ModuleMember -Function ConvertTo-CleanName, Update-AcraCache, Import-AcraIndex, Test-AcraLive, Find-AcraUen
