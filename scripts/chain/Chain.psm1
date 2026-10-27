# Chain controller scripts. The only code that writes a lane's rotation-log.csv,
# reports/chain-telemetry.csv and approvals.csv. Files live in the lane folder in
# the workspace, never in git. Called from the chain's own session, one write at a time.
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\LaneSettings.psm1') -DisableNameChecking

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
    # Same folder name Select-Prospects gives a pick; returned only if it exists.
    $namePart = ("$($Row.name)".ToLowerInvariant() -replace '\b(pte|ltd|private|limited)\b', '' -replace '[^a-z0-9]+', '-').Trim('-')
    $keyPart = ($Row.key.Substring($Row.key.IndexOf(':') + 1).ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
    $slug = if ($Row.uen) { "$namePart-$keyPart".Trim('-') } elseif ($namePart) { $namePart } else { $keyPart }
    $dir = Join-Path $LaneDir "prospects/$slug"
    if (Test-Path -LiteralPath $dir) { $dir } else { '' }
}

function Get-ChainBatch {
    param([Parameter(Mandatory)][string]$LaneDir)
    $part = @(Read-Register $LaneDir | Where-Object { $script:NextStage.Contains($_.status) } | ForEach-Object {
            [pscustomobject]@{ key = $_.key; folder = (Get-ProspectFolder $LaneDir $_); status = $_.status; NextStage = $script:NextStage[$_.status] }
        })
    $target = (Read-LaneSettings (Join-Path $LaneDir 'lane.md')).daily_target
    [pscustomobject]@{ Prospects = $part; NewPicksNeeded = [Math]::Max(0, $target - $part.Count) }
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

function Add-Approval {
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$ItemPath,
        [Parameter(Mandatory)][ValidateSet('approved', 'rejected')][string]$Decision, [string]$Note = ''
    )
    $file = Get-Item -LiteralPath $ItemPath
    $laneFull = (Get-Item -LiteralPath $LaneDir).FullName.TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
    if (-not $file.FullName.StartsWith($laneFull, [StringComparison]::OrdinalIgnoreCase)) { throw "Item '$ItemPath' is not inside the lane folder." }
    $item = $file.FullName.Substring($laneFull.Length).Replace([string][char]92, '/')
    $version = "$($file.Name)@$((Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.Substring(0, 12))"
    Invoke-WithLaneLock $LaneDir {
        [pscustomobject][ordered]@{ time = (Get-Date).ToString('s'); item = $item; version = $version; decision = $Decision; note = $Note } |
            Export-Csv -LiteralPath (Join-Path $LaneDir 'approvals.csv') -Append -NoTypeInformation -Encoding utf8
    }
}

Export-ModuleMember -Function Get-ChainBatch, Get-RotationRow, Add-ChainTelemetry, Add-Approval
