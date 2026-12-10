# The only code that writes a lane's prospect files. Every status change goes
# through Set-ProspectStatus, which checks the move and appends the log row.
# Files live in the lane folder (lanes/<lane>/) in the workspace, never in git.

$script:MainPath = @('found', 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved', 'sent', 'replied', 'meeting-booked', 'meeting-held')
$script:OffPath = @('not-qualified', 'closed')
$script:RegisterColumns = @('key', 'uen', 'name', 'status', 'reasons', 'first_seen', 'last_seen', 'phone', 'website', 'grade', 'sources', 'other_lanes', 'skipped', 'agency', 'staff', 'hook_arm', 'website_checked')

function Get-LaneFiles {
    param([Parameter(Mandatory)][string]$LaneDir)
    [pscustomobject]@{
        Register   = Join-Path $LaneDir 'prospects.csv'
        Log        = Join-Path $LaneDir 'prospect-log.csv'
        Evidence   = Join-Path $LaneDir 'evidence.csv'
        Matches    = Join-Path $LaneDir 'match-answers.csv'
        Unresolved = Join-Path $LaneDir 'unresolved-ads.csv'
        Incidents  = Join-Path $LaneDir 'hook-incidents.csv'
    }
}

function Get-FullPath([string]$Path) { [IO.Path]::GetFullPath($Path) }

# A batch holds one lane's register in memory with a key index and buffers the
# add-only appends, so a refresh over thousands of rows reads and writes each
# file once. Every mutator opens its own batch when none is open.
$script:Batch = $null

function Test-InBatch([string]$LaneDir) { $script:Batch -and $script:Batch.Lane -eq (Get-FullPath $LaneDir) }

function Start-RegisterBatch {
    param([Parameter(Mandatory)][string]$LaneDir)
    if ($script:Batch) { throw 'A register batch is already open.' }
    # One run per lane at a time: an exclusive lock file, held until the batch ends.
    $lockPath = Join-Path $LaneDir 'prospect-engine.lock'
    try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') }
    catch [IO.IOException] { throw "Lane '$LaneDir' is in use by another prospect-engine run. Wait for it to finish." }
    try {
        $rows = [Collections.Generic.List[object]]::new()
        $path = (Get-LaneFiles $LaneDir).Register
        if (Test-Path -LiteralPath $path) { foreach ($r in Import-Csv -LiteralPath $path) { $rows.Add($r) } }
        $index = @{}; foreach ($r in $rows) { $index[$r.key] = $r }
    }
    catch { $lock.Dispose(); throw }
    $script:Batch = @{ Lane = (Get-FullPath $LaneDir); Rows = $rows; Index = $index; Appends = [ordered]@{}; Dirty = $false; Lock = $lock }
}

function Complete-RegisterBatch {
    $b = $script:Batch
    if (-not $b) { return }
    $script:Batch = $null
    try {
    # Add-only files first (safe to replay), then the register swap last.
    foreach ($p in $b.Appends.Keys) { $b.Appends[$p] | Export-Csv -LiteralPath $p -Append -NoTypeInformation -Encoding utf8 }
    if ($b.Dirty) { Write-RegisterFile $b.Lane $b.Rows }
    }
    finally { $b.Lock.Dispose() }
}

function Stop-RegisterBatch {
    # Drops an open batch without writing anything (used when a run fails).
    if ($script:Batch) { $script:Batch.Lock.Dispose() }
    $script:Batch = $null
}

function Invoke-InBatch([string]$LaneDir, [scriptblock]$Body) {
    if (Test-InBatch $LaneDir) { return & $Body }
    Start-RegisterBatch $LaneDir
    try { $out = & $Body } catch { Stop-RegisterBatch; throw }
    Complete-RegisterBatch
    $out
}

function Read-Rows([string]$Path) {
    $rows = if (Test-Path -LiteralPath $Path) { @(Import-Csv -LiteralPath $Path) } else { @() }
    if ($script:Batch -and $script:Batch.Appends.Contains($Path)) { $rows += @($script:Batch.Appends[$Path]) }
    $rows
}

function Add-Row([string]$Path, [pscustomobject]$Row) {
    # Add-only: rows are appended, never rewritten.
    if ($script:Batch -and (Get-FullPath $Path).StartsWith($script:Batch.Lane)) {
        if (-not $script:Batch.Appends.Contains($Path)) { $script:Batch.Appends[$Path] = [Collections.Generic.List[object]]::new() }
        $script:Batch.Appends[$Path].Add($Row)
        return
    }
    $Row | Export-Csv -LiteralPath $Path -Append -NoTypeInformation -Encoding utf8
}

function Write-RegisterFile([string]$LaneDir, $Rows) {
    # Written to a temporary file and swapped in, so an interrupted run never leaves half a register.
    $path = (Get-LaneFiles $LaneDir).Register
    $tmp = "$path.tmp"
    if (-not $Rows -or $Rows.Count -eq 0) { Set-Content -LiteralPath $tmp -Value ('"' + ($script:RegisterColumns -join '","') + '"') -Encoding utf8 }
    else { $Rows | Select-Object $script:RegisterColumns | Export-Csv -LiteralPath $tmp -NoTypeInformation -Encoding utf8 }
    Move-Item -LiteralPath $tmp -Destination $path -Force
}

function Read-Register {
    param([Parameter(Mandatory)][string]$LaneDir)
    if (Test-InBatch $LaneDir) { return @($script:Batch.Rows) }
    $path = (Get-LaneFiles $LaneDir).Register
    if (Test-Path -LiteralPath $path) { @(Import-Csv -LiteralPath $path) } else { @() }
}

function Get-Company {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key)
    if (Test-InBatch $LaneDir) { return $script:Batch.Index[$Key] }
    Read-Register $LaneDir | Where-Object key -EQ $Key | Select-Object -First 1
}

function Test-StatusMove {
    param([string]$From, [Parameter(Mandatory)][string]$To)
    if ($To -notin $script:MainPath + $script:OffPath) { return $false }
    if (-not $From) { return $To -in @('found', 'not-qualified') }
    if ($From -eq 'closed') { return $false }
    if ($To -eq 'closed') { return $true }
    if ($To -eq 'not-qualified') { return $From -in @('found', 'qualified', 'selected') }
    if ($From -eq 'not-qualified') { return $To -eq 'qualified' }
    # Two returns the plan allows: a skipped pick, and a rejected pack.
    if ($From -in @('selected', 'contacts-found', 'pack-ready') -and $To -eq 'qualified') { return $true }
    if ($From -eq 'approved' -and $To -eq 'pack-ready') { return $true }
    if ($To -eq 'contacts-found') { return $From -eq 'selected' }
    $script:MainPath.IndexOf($To) -gt $script:MainPath.IndexOf($From)
}

function Get-ProspectSlug($Row) {
    # Folder name under prospects/. The key makes it unique even when two companies share a name.
    $namePart = ("$($Row.name)".ToLowerInvariant() -replace '\b(pte|ltd|private|limited)\b', '' -replace '[^a-z0-9]+', '-').Trim('-')
    $keyPart = ($Row.key.Substring($Row.key.IndexOf(':') + 1).ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    if ($Row.uen) { "$namePart-$keyPart".Trim('-') } elseif ($namePart) { $namePart } else { $keyPart }
}

$script:HookArmWeights = [ordered]@{ 'A' = 1; 'B+' = 1; 'B-' = 1 }   # A ordinary (control), B+ positive fact, B- negative public pattern; the value is the arm's places per turn. A new arm is one more entry; sends take turns in this order.
$script:HookArms = @($script:HookArmWeights.Keys)
$script:SourceArm = 'B-'                 # given only when a negative public source was found; the others take turns

function Get-HookArmList { $script:HookArms }

function Get-HookArmWeight([string]$Arm) { [Math]::Max(1, [int]$script:HookArmWeights[$Arm]) }   # at least 1, so an arm can never stall the rotation

function Test-HookArm([string]$Arm) { $Arm -cin $script:HookArms }

function Assert-HookArmField([hashtable]$Fields) {
    if ($Fields.ContainsKey('hook_arm')) { throw 'hook_arm is written only by scripts/prospect-engine/Set-HookArm.ps1.' }
}

function Write-HookArm($Row, [string]$Arm) {
    if ($Row.PSObject.Properties.Name -notcontains 'hook_arm') { $Row | Add-Member -NotePropertyName hook_arm -NotePropertyValue '' }
    $Row.hook_arm = $Arm; $script:Batch.Dirty = $true
}

function Test-ApprovedCompany([string]$LaneDir, $Row) {
    # Past pack-ready, or any approved approvals.csv row for its folder: an old approval must never cover a B- send.
    if ($script:MainPath.IndexOf($Row.status) -gt $script:MainPath.IndexOf('pack-ready') -or $Row.status -eq 'closed') { return $true }
    $slug = Get-ProspectSlug $Row
    [bool]@(Read-Rows (Join-Path $LaneDir 'approvals.csv') | Where-Object { $_.decision -eq 'approved' -and ($_.item -split '/')[1] -eq $slug }).Count
}

function Set-HookArm {
    # A company keeps a valid arm. Otherwise B- when a negative public source was found (refused once the company has an approval
    # or is past pack-ready), else, with a positive fact found, the turn-taking arm of A and B+ with fewest companies in the register (ties go
    # to A), else A. Returns the arm.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [switch]$NegativeSourceFound, [switch]$PositiveFactFound)
    $own = -not (Test-InBatch $LaneDir)
    for ($try = 1; $own; $try++) {   # parallel collateral-prep runs: wait up to ~5 s for the lane lock
        try { Start-RegisterBatch $LaneDir; break } catch { if ($try -ge 50 -or $_.Exception.Message -notmatch 'is in use') { throw }; Start-Sleep -Milliseconds 100 }
    }
    try { $arm = Set-HookArmInBatch $LaneDir $Key $NegativeSourceFound $PositiveFactFound } catch { if ($own) { Stop-RegisterBatch }; throw }
    if ($own) { Complete-RegisterBatch }
    $arm
}

function Set-HookArmInBatch([string]$LaneDir, [string]$Key, [bool]$NegativeSourceFound, [bool]$PositiveFactFound) {
    & {
        $row = Get-Company $LaneDir $Key
        if (-not $row) { throw "No company with key '$Key'." }
        if (Test-HookArm $row.hook_arm) { return $row.hook_arm }
        $arm = if ($NegativeSourceFound) {
            if (Test-ApprovedCompany $LaneDir $row) { throw "Refused: $Key already has an approval or is past pack-ready, so it cannot take $($script:SourceArm)." }
            $script:SourceArm
        } elseif (-not $PositiveFactFound) { 'A' } else {
            $rows = @(Read-Register $LaneDir)
            $script:HookArms | Where-Object { $_ -ne $script:SourceArm } | Sort-Object -Stable { $a = $_; @($rows | Where-Object { $_.hook_arm -ceq $a }).Count } | Select-Object -First 1
        }
        Write-HookArm $row $arm
        $arm
    }
}

function Update-LegacyHookArms {
    # One-off migration: a legacy 'B' becomes 'B+'; a company with no valid arm that is pack-ready or further, or has a send-queue or
    # send-log row, gets 'A' (never B-). Everything else stays blank. Returns the counts.
    param([Parameter(Mandatory)][string]$LaneDir)
    $touched = @{}
    foreach ($f in @('send-queue.csv') + @(Get-ChildItem -LiteralPath $LaneDir -Filter 'sends-*.csv' -Name -ErrorAction SilentlyContinue)) {
        foreach ($r in Read-Rows (Join-Path $LaneDir $f)) { $touched[$r.key] = $true }
    }
    Invoke-InBatch $LaneDir {
        $n = [ordered]@{ BToBPlus = 0; BlankToA = 0; LeftBlank = 0 }
        foreach ($row in @(Read-Register $LaneDir)) {
            if ($row.hook_arm -ceq 'B') { Write-HookArm $row 'B+'; $n.BToBPlus++ }
            elseif (Test-HookArm $row.hook_arm) { continue }
            elseif ($script:MainPath.IndexOf($row.status) -ge $script:MainPath.IndexOf('pack-ready') -or $touched[$row.key]) { Write-HookArm $row 'A'; $n.BlankToA++ }
            else { $n.LeftBlank++ }
        }
        [pscustomobject]$n
    }
}

function Get-HookArms {
    # Company key -> arm, for the companies that have a valid one.
    param([Parameter(Mandatory)][string]$LaneDir)
    $m = @{}
    foreach ($r in Read-Register $LaneDir) { if (Test-HookArm $r.hook_arm) { $m[$r.key] = $r.hook_arm } }
    $m
}

function Add-HookIncident {
    # A reported block or report of a sent message, on the owner's word. Kept apart from the status log, which cannot hold it.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][ValidateSet('whatsapp', 'email')][string]$Channel, [Parameter(Mandatory)][ValidateSet('blocked', 'reported')][string]$Kind)
    Add-Row (Get-LaneFiles $LaneDir).Incidents ([pscustomobject]@{ time = (Get-Date).ToString('s'); key = $Key; channel = $Channel; kind = $Kind })
}

function Get-HookIncident {
    param([Parameter(Mandatory)][string]$LaneDir)
    Read-Rows (Get-LaneFiles $LaneDir).Incidents
}

function Get-MainPath { $script:MainPath }

function Set-ProspectStatus {
    param(
        [Parameter(Mandatory)][string]$LaneDir,
        [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$To,
        [Parameter(Mandatory)][string]$Actor,
        [string]$Reason = '',
        [ValidateSet('', 'yes', 'no')][string]$Positive = ''
    )
    Invoke-InBatch $LaneDir {
        $row = Get-Company $LaneDir $Key
        if (-not $row) { throw "No company with key '$Key' in $LaneDir." }
        $from = $row.status
        if (-not (Test-StatusMove $from $To)) { throw "Move from '$from' to '$To' is not allowed for '$Key'." }
        $now = (Get-Date).ToString('s')
        $log = (Get-LaneFiles $LaneDir).Log
        # A jump from sent straight to a booked meeting also records the positive reply.
        if ($from -eq 'sent' -and $To -in @('meeting-booked', 'meeting-held')) {
            Add-Row $log ([pscustomobject]@{ time = $now; key = $Key; from = $from; to = 'replied'; actor = $Actor; reason = 'implied by meeting'; positive = 'yes' })
        }
        $row.status = $To
        if ($To -eq 'not-qualified') { $row.reasons = $Reason } elseif ($To -eq 'qualified') { $row.reasons = '' }
        if ($from -in @('selected', 'contacts-found', 'pack-ready') -and $To -eq 'qualified') { $row.skipped = 'yes' }
        $script:Batch.Dirty = $true
        Add-Row $log ([pscustomobject]@{ time = $now; key = $Key; from = $from; to = $To; actor = $Actor; reason = $Reason; positive = $Positive })
    }
}

function Add-Company {
    # Adds a new company as found. Status moves after this go through Set-ProspectStatus.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][hashtable]$Company, [string]$Actor = 'engine')
    Assert-HookArmField $Company
    Invoke-InBatch $LaneDir {
        if (Get-Company $LaneDir $Company.key) { throw "Company '$($Company.key)' already exists." }
        $today = (Get-Date).ToString('yyyy-MM-dd')
        $fields = [ordered]@{}
        foreach ($c in $script:RegisterColumns) { $fields[$c] = '' }
        foreach ($k in $Company.Keys) { if ($fields.Contains($k)) { $fields[$k] = [string]$Company[$k] } }
        $fields.status = 'found'; $fields.first_seen = $today; $fields.last_seen = $today
        $new = [pscustomobject]$fields
        $script:Batch.Rows.Add($new); $script:Batch.Index[$new.key] = $new; $script:Batch.Dirty = $true
        Add-Row (Get-LaneFiles $LaneDir).Log ([pscustomobject]@{ time = (Get-Date).ToString('s'); key = $new.key; from = ''; to = 'found'; actor = $Actor; reason = ''; positive = '' })
    }
}

function Update-Company {
    # Changes non-status fields (last seen, phone, website, grade, sources, overlap, reasons).
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][hashtable]$Fields)
    if ($Fields.ContainsKey('status')) { throw 'Use Set-ProspectStatus to change status.' }
    Assert-HookArmField $Fields
    Invoke-InBatch $LaneDir {
        $row = Get-Company $LaneDir $Key
        if (-not $row) { throw "No company with key '$Key'." }
        foreach ($k in $Fields.Keys) {
            # A register written before a column existed gains it on first use.
            if ($row.PSObject.Properties.Name -notcontains $k) { $row | Add-Member -NotePropertyName $k -NotePropertyValue '' }
            $row.$k = [string]$Fields[$k]
        }
        $script:Batch.Dirty = $true
    }
}

function Merge-Company {
    # Keeps one row: the furthest status reached, evidence of both, under the surviving key.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$KeepKey, [Parameter(Mandatory)][string]$DropKey, [string]$Actor = 'engine')
    Invoke-InBatch $LaneDir {
        $keep = Get-Company $LaneDir $KeepKey
        $drop = Get-Company $LaneDir $DropKey
        if (-not $keep -or -not $drop) { throw "Both '$KeepKey' and '$DropKey' must exist." }
        $blockSource = (Test-ApprovedCompany $LaneDir $keep) -and -not (Test-ApprovedCompany $LaneDir $drop)   # before the status lift
        $rankOf = { param($s) if ($s -eq 'closed') { 100 } elseif ($s -eq 'not-qualified') { -1 } else { $script:MainPath.IndexOf($s) } }
        if ((& $rankOf $drop.status) -gt (& $rankOf $keep.status)) { $keep.status = $drop.status; $keep.reasons = $drop.reasons }
        $keep.sources = (@($keep.sources -split ';') + @($drop.sources -split ';') | Where-Object { $_ } | Select-Object -Unique) -join ';'
        foreach ($f in 'uen', 'phone', 'website', 'grade', 'agency', 'staff', 'hook_arm') {
            if ($keep.PSObject.Properties.Name -notcontains $f) { $keep | Add-Member -NotePropertyName $f -NotePropertyValue '' }
            if (-not $keep.$f -and -not ($f -eq 'hook_arm' -and $drop.$f -ceq $script:SourceArm -and $blockSource)) { $keep.$f = $drop.$f }   # never B- onto an approved row from an unapproved one
        }
        [void]$script:Batch.Rows.Remove($drop); $script:Batch.Index.Remove($DropKey); $script:Batch.Dirty = $true
        # The dropped key now points at the kept one, so its evidence follows and a refresh never re-adds it.
        Add-Row (Get-LaneFiles $LaneDir).Matches ([pscustomobject]@{ time = (Get-Date).ToString('s'); key_a = $DropKey; key_b = $KeepKey; answer = 'merged' })
        Add-Row (Get-LaneFiles $LaneDir).Log ([pscustomobject]@{ time = (Get-Date).ToString('s'); key = $KeepKey; from = "merged:$DropKey"; to = $keep.status; actor = $Actor; reason = 'merge'; positive = '' })
    }
}

function Add-Evidence {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][pscustomobject]$Evidence)
    Add-Row (Get-LaneFiles $LaneDir).Evidence $Evidence
}

function Get-MergedInto {
    # Map of merged-away key -> surviving key, following chains of merges.
    param([Parameter(Mandatory)][string]$LaneDir)
    $map = @{}
    foreach ($m in Read-Rows (Get-LaneFiles $LaneDir).Matches | Where-Object answer -EQ 'merged') { $map[$m.key_a] = $m.key_b }
    foreach ($k in @($map.Keys)) { $seen = @{}; $t = $map[$k]; while ($map.ContainsKey($t) -and -not $seen[$t]) { $seen[$t] = $true; $t = $map[$t] }; $map[$k] = $t }
    $map
}

function Get-Evidence {
    # Evidence is stored under the key it was found with; merged keys count for the surviving company.
    param([Parameter(Mandatory)][string]$LaneDir, [string]$Key)
    $rows = Read-Rows (Get-LaneFiles $LaneDir).Evidence
    if (-not $Key) { return $rows }
    $merged = Get-MergedInto $LaneDir
    @($rows | Where-Object { $_.key -eq $Key -or $merged[$_.key] -eq $Key })
}

function Get-StatusLog {
    param([Parameter(Mandatory)][string]$LaneDir)
    Read-Rows (Get-LaneFiles $LaneDir).Log
}

$script:WebsiteCheckFrom = if ($env:WEBSITE_CHECK_FROM) { $env:WEBSITE_CHECK_FROM } else { '2026-12-11' }   # picks before this date predate the live-website check

function Get-UncheckedPicks {
    # Selected companies (picked since the check began) whose live website is not yet confirmed, each with its pick time.
    param([Parameter(Mandatory)][string]$LaneDir)
    $open = @{}; foreach ($r in Read-Register $LaneDir | Where-Object { $_.status -eq 'selected' -and -not ($_.website -and $_.website_checked) }) { $open[$r.key] = $true }
    foreach ($l in Get-StatusLog $LaneDir | Where-Object { $_.to -eq 'selected' -and $open[$_.key] -and "$($_.time)" -ge $script:WebsiteCheckFrom }) {
        $open.Remove($l.key); [pscustomobject]@{ Key = $l.key; Picked = [datetime]$l.time }
    }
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

Export-ModuleMember -Function Get-MergedInto, Get-LaneFiles, Start-RegisterBatch, Complete-RegisterBatch, Stop-RegisterBatch, Read-Register, Get-Company, Get-UncheckedPicks, Get-MainPath, Get-ProspectSlug, Get-HookArmList, Get-HookArmWeight, Test-HookArm, Set-HookArm, Update-LegacyHookArms, Get-HookArms, Add-HookIncident, Get-HookIncident, Test-StatusMove, Set-ProspectStatus, Add-Company, Update-Company, Merge-Company, Add-Evidence, Get-Evidence, Get-StatusLog, Add-MatchAnswer, Get-MatchAnswer, Add-UnresolvedAd, Get-UnresolvedAd, Resolve-UnresolvedAd
