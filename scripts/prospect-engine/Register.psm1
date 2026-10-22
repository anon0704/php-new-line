# The only code that writes a lane's prospect files. Every status change goes
# through Set-ProspectStatus, which checks the move and appends the log row.
# Files live in the lane folder (lanes/<lane>/) in the workspace, never in git.

$script:MainPath = @('found', 'qualified', 'selected', 'pack-ready', 'approved', 'sent', 'replied', 'meeting-booked', 'meeting-held')
$script:OffPath = @('not-qualified', 'closed')
$script:RegisterColumns = @('key', 'uen', 'name', 'status', 'reasons', 'first_seen', 'last_seen', 'phone', 'website', 'grade', 'sources', 'other_lanes', 'rank_reason', 'skipped')

function Get-LaneFiles {
    param([Parameter(Mandatory)][string]$LaneDir)
    [pscustomobject]@{
        Register   = Join-Path $LaneDir 'prospects.csv'
        Log        = Join-Path $LaneDir 'prospect-log.csv'
        Evidence   = Join-Path $LaneDir 'evidence.csv'
        Matches    = Join-Path $LaneDir 'match-answers.csv'
        Unresolved = Join-Path $LaneDir 'unresolved-ads.csv'
    }
}

function Read-Rows([string]$Path) {
    if (Test-Path -LiteralPath $Path) { @(Import-Csv -LiteralPath $Path) } else { @() }
}

function Add-Row([string]$Path, [pscustomobject]$Row) {
    # Add-only: rows are appended, never rewritten.
    $Row | Export-Csv -LiteralPath $Path -Append -NoTypeInformation -Encoding utf8
}

function Read-Register {
    param([Parameter(Mandatory)][string]$LaneDir)
    Read-Rows (Get-LaneFiles $LaneDir).Register
}

function Save-Register {
    param([Parameter(Mandatory)][string]$LaneDir, [object[]]$Rows)
    $path = (Get-LaneFiles $LaneDir).Register
    if (-not $Rows) { Set-Content -LiteralPath $path -Value ('"' + ($script:RegisterColumns -join '","') + '"') -Encoding utf8; return }
    $Rows | Select-Object $script:RegisterColumns | Export-Csv -LiteralPath $path -NoTypeInformation -Encoding utf8
}

function Test-StatusMove {
    param([string]$From, [Parameter(Mandatory)][string]$To)
    if ($To -notin $script:MainPath + $script:OffPath) { return $false }
    if (-not $From) { return $To -in @('found', 'not-qualified') }
    if ($From -eq 'closed') { return $false }
    if ($To -eq 'closed') { return $true }
    if ($To -eq 'not-qualified') { return $From -in @('found', 'qualified') }
    if ($From -eq 'not-qualified') { return $To -eq 'qualified' }
    # Two returns the plan allows: a skipped pick, and a rejected pack.
    if ($From -eq 'selected' -and $To -eq 'qualified') { return $true }
    if ($From -eq 'approved' -and $To -eq 'pack-ready') { return $true }
    $script:MainPath.IndexOf($To) -gt $script:MainPath.IndexOf($From)
}

function Set-ProspectStatus {
    param(
        [Parameter(Mandatory)][string]$LaneDir,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$To,
        [Parameter(Mandatory)][string]$Actor,
        [string]$Reason = '',
        [ValidateSet('', 'yes', 'no')][string]$Positive = ''
    )
    $rows = @(Read-Register $LaneDir)
    $row = $rows | Where-Object key -EQ $Key | Select-Object -First 1
    if (-not $row) { throw "No company with key '$Key' in $LaneDir." }
    $from = $row.status
    if (-not (Test-StatusMove $from $To)) { throw "Move from '$from' to '$To' is not allowed for '$Key'." }
    $now = (Get-Date).ToString('s')
    $files = Get-LaneFiles $LaneDir
    # A jump from sent straight to a booked meeting also records the positive reply.
    if ($from -eq 'sent' -and $To -in @('meeting-booked', 'meeting-held')) {
        Add-Row $files.Log ([pscustomobject]@{ time = $now; key = $Key; from = $from; to = 'replied'; actor = $Actor; reason = 'implied by meeting'; positive = 'yes' })
    }
    $row.status = $To
    $row.reasons = if ($To -eq 'not-qualified') { $Reason } elseif ($To -eq 'qualified') { '' } else { $row.reasons }
    if ($from -eq 'selected' -and $To -eq 'qualified') { $row.skipped = 'yes' }
    Save-Register $LaneDir $rows
    Add-Row $files.Log ([pscustomobject]@{ time = $now; key = $Key; from = $from; to = $To; actor = $Actor; reason = $Reason; positive = $Positive })
}

function Add-Company {
    # Adds a new company as found. Status moves after this go through Set-ProspectStatus.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][hashtable]$Company, [string]$Actor = 'engine')
    $rows = @(Read-Register $LaneDir)
    if ($rows | Where-Object key -EQ $Company.key) { throw "Company '$($Company.key)' already exists." }
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $row = [ordered]@{}
    foreach ($c in $script:RegisterColumns) { $row[$c] = '' }
    foreach ($k in $Company.Keys) { if ($row.Contains($k)) { $row[$k] = [string]$Company[$k] } }
    $row.status = 'found'; $row.first_seen = $today; $row.last_seen = $today
    $rows += [pscustomobject]$row
    Save-Register $LaneDir $rows
    Add-Row (Get-LaneFiles $LaneDir).Log ([pscustomobject]@{ time = (Get-Date).ToString('s'); key = $Company.key; from = ''; to = 'found'; actor = $Actor; reason = ''; positive = '' })
}

function Update-Company {
    # Changes non-status fields (last seen, phone, website, grade, sources, overlap, rank reason).
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][hashtable]$Fields)
    if ($Fields.ContainsKey('status')) { throw 'Use Set-ProspectStatus to change status.' }
    $rows = @(Read-Register $LaneDir)
    $row = $rows | Where-Object key -EQ $Key | Select-Object -First 1
    if (-not $row) { throw "No company with key '$Key'." }
    foreach ($k in $Fields.Keys) { $row.$k = [string]$Fields[$k] }
    Save-Register $LaneDir $rows
}

function Merge-Company {
    # Keeps one row: the furthest status reached, evidence of both, under the surviving key.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$KeepKey, [Parameter(Mandatory)][string]$DropKey, [string]$Actor = 'engine')
    $rows = @(Read-Register $LaneDir)
    $keep = $rows | Where-Object key -EQ $KeepKey | Select-Object -First 1
    $drop = $rows | Where-Object key -EQ $DropKey | Select-Object -First 1
    if (-not $keep -or -not $drop) { throw "Both '$KeepKey' and '$DropKey' must exist." }
    $rankOf = { param($s) if ($s -eq 'closed') { 100 } elseif ($s -eq 'not-qualified') { -1 } else { $script:MainPath.IndexOf($s) } }
    if ((& $rankOf $drop.status) -gt (& $rankOf $keep.status)) { $keep.status = $drop.status; $keep.reasons = $drop.reasons }
    $keep.sources = (@($keep.sources -split ';') + @($drop.sources -split ';') | Where-Object { $_ } | Select-Object -Unique) -join ';'
    foreach ($f in 'uen', 'phone', 'website', 'grade') { if (-not $keep.$f) { $keep.$f = $drop.$f } }
    Save-Register $LaneDir @($rows | Where-Object key -NE $DropKey)
    $files = Get-LaneFiles $LaneDir
    Add-Row $files.Log ([pscustomobject]@{ time = (Get-Date).ToString('s'); key = $KeepKey; from = "merged:$DropKey"; to = $keep.status; actor = $Actor; reason = 'merge'; positive = '' })
}

function Add-Evidence {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][pscustomobject]$Evidence)
    Add-Row (Get-LaneFiles $LaneDir).Evidence $Evidence
}

function Get-Evidence {
    param([Parameter(Mandatory)][string]$LaneDir, [string]$Key)
    $rows = Read-Rows (Get-LaneFiles $LaneDir).Evidence
    if ($Key) { @($rows | Where-Object key -EQ $Key) } else { $rows }
}

function Get-StatusLog {
    param([Parameter(Mandatory)][string]$LaneDir)
    Read-Rows (Get-LaneFiles $LaneDir).Log
}

function Add-MatchAnswer {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$KeyA, [Parameter(Mandatory)][string]$KeyB, [Parameter(Mandatory)][ValidateSet('yes', 'no')][string]$Answer)
    Add-Row (Get-LaneFiles $LaneDir).Matches ([pscustomobject]@{ time = (Get-Date).ToString('s'); key_a = $KeyA; key_b = $KeyB; answer = $Answer })
}

function Get-MatchAnswer {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$KeyA, [Parameter(Mandatory)][string]$KeyB)
    $hit = Read-Rows (Get-LaneFiles $LaneDir).Matches | Where-Object { ($_.key_a -eq $KeyA -and $_.key_b -eq $KeyB) -or ($_.key_a -eq $KeyB -and $_.key_b -eq $KeyA) } | Select-Object -Last 1
    if ($hit) { $hit.answer } else { $null }
}

function Add-UnresolvedAd {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][pscustomobject]$Ad)
    if (Read-Rows (Get-LaneFiles $LaneDir).Unresolved | Where-Object record_id -EQ $Ad.record_id) { return }
    Add-Row (Get-LaneFiles $LaneDir).Unresolved $Ad
}

function Get-UnresolvedAd {
    # An ad is resolved once a later row records the employer it belongs to.
    param([Parameter(Mandatory)][string]$LaneDir)
    $rows = Read-Rows (Get-LaneFiles $LaneDir).Unresolved
    $resolved = @($rows | Where-Object resolved_key | ForEach-Object record_id)
    @($rows | Where-Object { -not $_.resolved_key -and $_.record_id -notin $resolved })
}

function Resolve-UnresolvedAd {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$RecordId, [Parameter(Mandatory)][string]$CompanyKey)
    $ad = Read-Rows (Get-LaneFiles $LaneDir).Unresolved | Where-Object record_id -EQ $RecordId | Select-Object -First 1
    if (-not $ad) { throw "No unresolved ad '$RecordId'." }
    $copy = $ad.PSObject.Copy(); $copy.resolved_key = $CompanyKey
    Add-Row (Get-LaneFiles $LaneDir).Unresolved $copy
}

Export-ModuleMember -Function Get-LaneFiles, Read-Register, Save-Register, Test-StatusMove, Set-ProspectStatus, Add-Company, Update-Company, Merge-Company, Add-Evidence, Get-Evidence, Get-StatusLog, Add-MatchAnswer, Get-MatchAnswer, Add-UnresolvedAd, Get-UnresolvedAd, Resolve-UnresolvedAd
