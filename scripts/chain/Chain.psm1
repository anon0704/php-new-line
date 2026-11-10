# Chain controller scripts. The only code that writes a lane's rotation-log.csv,
# reports/chain-telemetry.csv and approvals.csv. Files live in the lane folder in
# the workspace, never in git. Writes come from the chain's own session, one at a time.
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\LaneSettings.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1') -DisableNameChecking

# Part-way statuses and the stage each continues at.
$script:NextStage = [ordered]@{ 'selected' = 'contact-discovery'; 'contacts-found' = 'collateral-prep'; 'pack-ready' = 'review' }

function Invoke-WithLaneLock([string]$LaneDir, [scriptblock]$Body) {
    $lockPath = Join-Path $LaneDir 'chain.lock'
    $lock = $null
    for ($i = 0; $i -lt 50 -and -not $lock; $i++) {
        try { $lock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None') }
        catch [IO.IOException] { Start-Sleep -Milliseconds 100 }
    }
    if (-not $lock) { throw "Lane '$LaneDir' chain files are in use. Wait and try again." }
    try { & $Body } finally { $lock.Dispose() }
}

function Get-ProspectFolder($LaneDir, $Row) {
    # Returned only if the pick's folder exists.
    $slug = Get-ProspectSlug $Row
    $dir = Join-Path $LaneDir "prospects/$slug"
    if (Test-Path -LiteralPath $dir) { $dir } else { '' }
}

function Get-ChainBatch {
    param([Parameter(Mandatory)][string]$LaneDir, [string[]]$Keys = @())
    $part = @(Read-Register $LaneDir | Where-Object { $script:NextStage.Contains($_.status) -and (-not $Keys -or $_.key -in $Keys) } | ForEach-Object {
            [pscustomobject]@{ key = $_.key; folder = (Get-ProspectFolder $LaneDir $_); status = $_.status; NextStage = $script:NextStage[$_.status] }
        })
    $missing = @($part | Where-Object { -not $_.folder } | ForEach-Object key)
    if ($missing) { throw "No prospect folder for: $($missing -join ', '). Create the folder(s) before running the chain." }
    $target = (Read-LaneSettings (Join-Path $LaneDir 'lane.md')).daily_target
    # An arm-B prospect at pack-ready waits on the owner's hook review, so it does not take a new pick's place.
    $arms = if (Test-HookTest $LaneDir) { Get-HookArms $LaneDir } else { @{} }
    $working = @($part | Where-Object { -not ($_.status -eq 'pack-ready' -and $arms[$_.key] -eq 'B') }).Count
    [pscustomobject]@{ Prospects = $part; NewPicksNeeded = if ($Keys) { 0 } else { [Math]::Max(0, $target - $working) } }
}

function Get-RotationRow {
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][int]$Rows)
    if ($Rows -lt 1) { throw 'Rows must be at least 1.' }
    $path = Join-Path $LaneDir 'rotation-log.csv'
    Invoke-WithLaneLock $LaneDir {
        $log = if (Test-Path -LiteralPath $path) { @(Import-Csv -LiteralPath $path) } else { @() }
        $hit = $log | Where-Object key -EQ $Key | Select-Object -First 1
        if ($hit) { return [int]$hit.row }
        $row = if ($log.Count) { ([int]$log[-1].row % $Rows) + 1 } else { 1 }
        [pscustomobject]@{ time = (Get-Date).ToString('s'); key = $Key; row = $row } | Export-Csv -LiteralPath $path -Append -NoTypeInformation -Encoding utf8
        $row
    }
}

function Add-ChainTelemetry {
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Run, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Stage, [double]$Minutes = 0, [int]$Tokens = 0, [string]$Subskills = '', [string]$Result = ''
    )
    $dir = Join-Path $LaneDir 'reports'
    New-Item -ItemType Directory -Force $dir | Out-Null
    Invoke-WithLaneLock $LaneDir {
        [pscustomobject][ordered]@{ run = $Run; time = (Get-Date).ToString('s'); key = $Key; stage = $Stage; minutes = $Minutes; tokens = $Tokens; subskills = $Subskills; result = $Result } |
            Export-Csv -LiteralPath (Join-Path $dir 'chain-telemetry.csv') -Append -NoTypeInformation -Encoding utf8
    }
}

function Get-ApprovalAttachments([string]$FilePath) {
    # Files named on the leading Attachment: lines, resolved as SendLog.psm1 does (relative to the parent of the file's folder);
    # portal-answers.md sits in the prospect folder, so its attachments are relative to that folder.
    $base = if ((Split-Path $FilePath -Leaf) -eq 'portal-answers.md') { Split-Path $FilePath -Parent } else { Split-Path (Split-Path $FilePath -Parent) -Parent }
    foreach ($line in Get-Content -LiteralPath $FilePath -Encoding utf8) {
        if ($line -notmatch '^(To|Subject|Attachment):\s*(.*)$') { break }
        if ($Matches[1] -eq 'Attachment' -and $Matches[2].Trim()) { Join-Path $base $Matches[2].Trim() }
    }
}

function Get-ApprovalRef([string]$LaneDir, [string]$ItemPath) {
    # The item (lane-relative path) and version (name@hash) an approvals.csv row names for this file as it is now.
    # The hash covers the file's bytes, then each attachment's bytes in header order; a missing attachment throws.
    $file = Get-Item -LiteralPath $ItemPath
    $laneFull = (Get-Item -LiteralPath $LaneDir).FullName.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (-not $file.FullName.StartsWith($laneFull, [StringComparison]::OrdinalIgnoreCase)) { throw "Item '$ItemPath' is not inside the lane folder." }
    $bytes = [Collections.Generic.List[byte]]::new()
    $bytes.AddRange([IO.File]::ReadAllBytes($file.FullName))
    $attachments = @(Get-ApprovalAttachments $file.FullName)
    if ($file.Name -eq 'portal-answers.md' -and -not $attachments.Count) { throw "'$ItemPath' names no Attachment: PDF." }
    foreach ($a in $attachments) {
        if (-not (Test-Path -LiteralPath $a -PathType Leaf)) { throw "Attachment '$a' is missing." }
        $bytes.AddRange([IO.File]::ReadAllBytes($a))
    }
    $hash = [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($bytes.ToArray())).Replace('-', '')
    @{ item = $file.FullName.Substring($laneFull.Length).Replace([string][char]92, '/')
       version = "$($file.Name)@$($hash.Substring(0, 12))" }
}

function Get-ApprovalPrint([string]$ItemPath) {
    # An outbox file's content as it would send (To, Subject, body as Read-Outbox reads it, attachment bytes), so a
    # copied-back draft with unchanged text matches though its bytes differ.
    $o = Read-Outbox $ItemPath
    $bytes = [Collections.Generic.List[byte]]::new()
    $bytes.AddRange([Text.Encoding]::UTF8.GetBytes("$($o.To)`n$($o.Subject)`n$($o.Body)"))
    foreach ($a in Get-ApprovalAttachments $ItemPath) { if (Test-Path -LiteralPath $a -PathType Leaf) { $bytes.AddRange([IO.File]::ReadAllBytes($a)) } }
    [BitConverter]::ToString([Security.Cryptography.SHA256]::HashData($bytes.ToArray())).Replace('-', '').Substring(0, 12)
}

$script:HookFirstN = 50

function Get-ArmBFolders([string]$LaneDir) {
    # Prospect folders of the lane's arm-B companies; none when the hook test is off.
    $b = @{}
    if (Test-HookTest $LaneDir) {
        foreach ($r in Read-Register $LaneDir) { if ($r.hook_arm -eq 'B') { $b[(Get-ProspectSlug $r)] = $true } }
    }
    $b
}

function Get-ArmBApproved([string]$LaneDir) {
    # Arm-B items (portal answers apart) with an approved row, against HookFirstN. A WhatsApp's further messages count with its first.
    $b = Get-ArmBFolders $LaneDir
    $path = Join-Path $LaneDir 'approvals.csv'
    $n = if (Test-Path -LiteralPath $path) {
        @(Import-Csv -LiteralPath $path | Where-Object { $_.decision -eq 'approved' -and $_.item -notlike '*/portal-answers.md' -and $b[($_.item -split '/')[1]] } |
                ForEach-Object { $_.item -replace '(/whatsapp2?)-\d+(\.txt)$', '$1$2' } | Select-Object -Unique).Count
    } else { 0 }
    [pscustomobject]@{ Count = $n; Limit = $script:HookFirstN }
}

function Start-ChainRun {
    # Marks the lane as inside a /chain-run: Add-Approval refuses to approve without a marker from the last 24 hours.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$RunId)
    Set-Content -LiteralPath (Join-Path $LaneDir 'chain-run.active') -Value $RunId
}

function Add-Approval {
    # -Named says the owner named this item. A bare yes never sets it, so it cannot approve an arm-B item
    # until HookFirstN arm-B items (portal answers apart) already have an approved row.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$ItemPath,
        [Parameter(Mandatory)][ValidateSet('approved', 'rejected')][string]$Decision, [string]$Note = '', [switch]$Named
    )
    $marker = Join-Path $LaneDir 'chain-run.active'
    if ($Decision -eq 'approved' -and -not ((Test-Path -LiteralPath $marker) -and (Get-Item -LiteralPath $marker).LastWriteTime -gt (Get-Date).AddHours(-24))) { throw 'Refused: approvals come only from a /chain-run (it starts with Start-ChainRun). Invoke the chain-run skill for this lane.' }
    $ref = Get-ApprovalRef $LaneDir $ItemPath
    if ($Decision -eq 'approved' -and -not $Named) {
        if ((Get-ArmBFolders $LaneDir)[($ref.item -split '/')[1]]) {
            $done = (Get-ArmBApproved $LaneDir).Count
            if ($done -lt $script:HookFirstN) { throw "Arm-B item '$($ref.item)' needs the owner to name it until $script:HookFirstN arm-B items are approved ($done so far)." }
        }
    }
    Invoke-WithLaneLock $LaneDir {
        [pscustomobject][ordered]@{ time = (Get-Date).ToString('s'); item = $ref.item; version = $ref.version; decision = $Decision; note = $Note } |
            Export-Csv -LiteralPath (Join-Path $LaneDir 'approvals.csv') -Append -NoTypeInformation -Encoding utf8
    }
}

Export-ModuleMember -Function Start-ChainRun, Get-ChainBatch, Get-RotationRow, Add-ChainTelemetry, Add-Approval, Get-ApprovalRef, Get-ApprovalPrint, Get-ArmBApproved
