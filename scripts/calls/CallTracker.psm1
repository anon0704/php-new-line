# Builds the owner's call-tracker.csv from every lane and logs the calls she records in it.
# Script only: no agent or model work. Lane files change only through Register and SendLog.
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1') -DisableNameChecking

$script:Columns = @('lane', 'company', 'number', 'folder', 'script', 'status', 'outcome', 'note', 'callback', 'called_at', 'logged')
$script:Outcomes = @('no-answer', 'voicemail', 'gatekeeper', 'spoke', 'callback', 'meeting', 'not-interested', 'wrong-number', 'dnc')
$script:Skip = @('replied', 'closed', 'not-qualified', 'meeting-booked', 'meeting-held')
$script:Order = @('sent', 'approved', 'pack-ready')

function Get-CallNumber([string]$Text) {
    # The first Singapore number after the first-call script heading, as '+65 XXXX XXXX'.
    $m = [regex]::Match($Text, '(?im)^#+ *First[- ]call script[^\n]*')
    if (-not $m.Success) { return '' }
    $part = $Text.Substring($m.Index + $m.Length, [Math]::Min(1500, $Text.Length - $m.Index - $m.Length))
    $n = [regex]::Match($part, '(\+65 ?)?([3689]\d{3}) ?(\d{4})')
    if ($n.Success) { "+65 $($n.Groups[2].Value) $($n.Groups[3].Value)" } else { '' }
}

function Read-Csv([string]$Path) { if (Test-Path -LiteralPath $Path) { @(Import-Csv -LiteralPath $Path) } else { @() } }

function Get-PackNumbers([string]$WorkspaceDir, [string[]]$Paths) {
    # Reads a text-pack.md only when its time changed since the cache saw it (Google Drive reads are slow).
    $cachePath = Join-Path $WorkspaceDir 'call-tracker.cache.csv'
    $cache = @{}; foreach ($c in Read-Csv $cachePath) { $cache[$c.path] = $c }
    $out = @{}
    $rows = foreach ($p in $Paths) {
        $t = (Get-Item -LiteralPath $p).LastWriteTimeUtc.ToString('o')
        $c = $cache[$p]
        $num = if ($c -and $c.time -eq $t) { $c.number } else { Get-CallNumber (Get-Content -LiteralPath $p -Raw) }
        $out[$p] = $num
        [pscustomobject]@{ path = $p; time = $t; number = $num }
    }
    $keep = @($cache.Values | Where-Object { $_.path -notin $Paths })
    @($keep + $rows) | Export-Csv -LiteralPath $cachePath -NoTypeInformation -Encoding utf8
    $out
}

function Get-LastCalls([string]$LaneDir) {
    $last = @{}
    foreach ($r in Read-Csv (Join-Path $LaneDir 'sends-call.csv')) { if ($r.result -eq 'sent') { $last[$r.folder] = $r } }
    $last
}

function Send-CallLog($Row, [string]$LaneDir, [string]$Key) {
    # Logs one recorded call; returns '' or why it could not.
    $folder = Split-Path $Row.folder -Leaf
    $msg = if ($Row.note) { "$($Row.outcome): $($Row.note)" } else { $Row.outcome }
    try {
        Start-Send -LaneDir $LaneDir -Channel call -Key $Key -Folder $folder -Recipient $Row.number
        Complete-Send -LaneDir $LaneDir -Channel call -Key $Key -Result sent -Message $msg -Actor owner
    } catch { return "$($Row.company): call not logged: $_" }
    try {
        if ($Row.outcome -eq 'meeting') { Set-ProspectStatus -LaneDir $LaneDir -Key $Key -To 'meeting-booked' -Actor owner -Reason 'call' }
        if ($Row.outcome -eq 'dnc') { Set-ProspectStatus -LaneDir $LaneDir -Key $Key -To 'closed' -Actor owner -Reason 'dnc' }
    } catch { return "$($Row.company): call logged, status not changed: $_" }
    ''
}

function Update-CallTracker {
    param([Parameter(Mandatory)][string]$WorkspaceDir)
    $path = Join-Path $WorkspaceDir 'call-tracker.csv'
    # Check the file is not open in Excel before anything changes (R9).
    if (Test-Path -LiteralPath $path) {
        try { [IO.File]::Open($path, 'Open', 'ReadWrite', 'None').Dispose() }
        catch { throw 'call-tracker.csv is open (close it in Excel and run again). Nothing changed.' }
    }
    $old = @{}; foreach ($r in Read-Csv $path) { $old["$($r.lane)/$(Split-Path $r.folder -Leaf)"] = $r }
    $notes = [Collections.Generic.List[string]]::new()
    $rows = foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory) {
        if ($lane.Name -eq 'send-test' -or -not (Test-Path -LiteralPath (Join-Path $lane.FullName 'prospects.csv'))) { continue }
        $register = @{}; foreach ($r in Read-Register $lane.FullName) { $register[(Get-ProspectSlug $r)] = $r }
        $packs = @(Get-ChildItem -LiteralPath (Join-Path $lane.FullName 'prospects') -Directory |
            ForEach-Object { Join-Path $_.FullName 'text-pack.md' } | Where-Object { Test-Path -LiteralPath $_ })
        $numbers = Get-PackNumbers $WorkspaceDir $packs
        $calls = Get-LastCalls $lane.FullName
        foreach ($p in $packs) {
            $dir = Split-Path $p -Parent; $slug = Split-Path $dir -Leaf; $reg = $register[$slug]
            $prev = $old["$($lane.Name)/$slug"]
            # A recorded call not yet logged keeps its row whatever happened since.
            $pending = $prev -and $prev.outcome -and $prev.logged -ne $prev.outcome
            if (-not $reg -or (-not $pending -and (-not $numbers[$p] -or $reg.status -in $script:Skip))) { continue }
            $row = [pscustomobject]@{ lane = $lane.Name; company = $reg.name; number = $(if ($numbers[$p]) { $numbers[$p] } else { $prev.number }); folder = $dir; script = $p
                status = $reg.status; outcome = ''; note = ''; callback = ''; called_at = ''; logged = '' }
            if ($prev) { foreach ($c in 'outcome', 'note', 'callback', 'called_at', 'logged') { $row.$c = $prev.$c } }
            elseif ($calls[$slug]) {
                # Seed from a call already in the lane's call log.
                $code, $text = $calls[$slug].error -split ': ', 2
                $row.outcome = $code; $row.note = "$text"; $row.called_at = $calls[$slug].time; $row.logged = $code
            }
            if ($row.outcome -and $row.logged -ne $row.outcome) {
                if ($row.outcome -notin $script:Outcomes) { $notes.Add("$($row.company): '$($row.outcome)' is not an outcome code; not logged.") }
                else {
                    $why = Send-CallLog $row $lane.FullName $reg.key
                    if ($why) { $notes.Add($why) }
                    if ($why -notmatch 'call not logged') { $row.called_at = (Get-Date).ToString('s'); $row.logged = $row.outcome }
                }
            }
            $row
        }
    }
    $sorted = @($rows | Sort-Object @{ e = { $i = $script:Order.IndexOf($_.status); if ($i -lt 0) { 99 } else { $i } } }, lane, company)
    $sorted | Select-Object $script:Columns | Export-Csv -LiteralPath $path -NoTypeInformation -Encoding utf8
    [pscustomobject]@{ Rows = $sorted.Count; ByLane = ($sorted | Group-Object lane | ForEach-Object { "$($_.Name) $($_.Count)" }) -join ', '; Notes = @($notes) }
}

Export-ModuleMember -Function Update-CallTracker, Get-CallNumber
