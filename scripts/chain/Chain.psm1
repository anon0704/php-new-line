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

function Test-PackSettled([string]$LaneDir, [string]$Key, [string]$Folder) {
    # Settled: some sendable email/WhatsApp outbox item is approved, and every approved one is queued or sent; with none, every LinkedIn item and portal answers are approved.
    Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendQueue.psm1') -DisableNameChecking   # here, not at the top: SendQueue imports this module
    $outbox = Join-Path $Folder 'outbox'
    if (-not (Test-Path -LiteralPath $outbox)) { return $false }
    $leaf = Split-Path $Folder -Leaf
    $all = @(Get-ChildItem -LiteralPath $outbox -File -Filter '*.txt' | Where-Object { $_.Name -match '^(email|whatsapp|linkedin)' -and $_.Name -notmatch '^whatsapp2?-\d+\.txt$' } | ForEach-Object {
            [pscustomobject]@{ key = $Key; folder = $leaf; channel = ($_.Name -replace '^(email|whatsapp|linkedin).*$', '$1'); file = "outbox/$($_.Name)" } })
    $all += @(Get-Item -LiteralPath (Join-Path $Folder 'portal-answers.md') -EA SilentlyContinue | ForEach-Object { [pscustomobject]@{ key = $Key; folder = $leaf; channel = 'portal'; file = 'portal-answers.md' } })
    $items = @($all | Where-Object { $_.channel -in 'email', 'whatsapp' }); $queue = Read-SendQueue $LaneDir
    if (-not $items) { return $all.Count -gt 0 -and -not (Get-UnapprovedItems -LaneDir $LaneDir -Items $all) }
    $items = @($items | Where-Object { -not (Get-RecipientFault $_.channel (Join-Path $Folder $_.file)) }); if (-not $items) { return $true }
    $no = @(Get-UnapprovedItems -LaneDir $LaneDir -Items $items); $latest = Get-LatestApprovals $LaneDir
    if ($no | Where-Object { $ref = try { Get-ApprovalRef $LaneDir (Join-Path $Folder $_.file) } catch { $null }; -not $ref -or $latest[$ref.item].decision -eq 'approved' }) { return $false }
    $items = @($items | Where-Object { $_ -notin $no }); if (-not $items) { return $false }
    -not ($items | Where-Object { $i = $_; -not ((Test-InLog $LaneDir $i) -or ($queue | Where-Object { $_.key -eq $i.key -and $_.channel -eq $i.channel -and $_.file -eq $i.file })) })
}

function Get-ChainBatch {
    param([Parameter(Mandatory)][string]$LaneDir, [string[]]$Keys = @(), [int]$Batch = 0)   # -Batch: the run's size, in place of the lane's daily target
    $part = @(Read-Register $LaneDir | Where-Object { $script:NextStage.Contains($_.status) -and (-not $Keys -or $_.key -in $Keys) } | ForEach-Object {
            [pscustomobject]@{ key = $_.key; folder = (Get-ProspectFolder $LaneDir $_); status = $_.status; NextStage = $script:NextStage[$_.status] }
        })
    $missing = @($part | Where-Object { -not $_.folder } | ForEach-Object key)
    if ($missing) { throw "No prospect folder for: $($missing -join ', '). Create the folder(s) before running the chain." }
    # A B- prospect at pack-ready waits on the owner's hook review, so it does not take a new pick's place or a place in a batch.
    $gated = Get-GatedFolders $LaneDir
    $isGated = { param($p) $p.status -eq 'pack-ready' -and $gated[(Split-Path $p.folder -Leaf)] }
    $part = @($part | Where-Object { (& $isGated $_) -or $_.status -ne 'pack-ready' -or -not (Test-PackSettled $LaneDir $_.key $_.folder) })   # a settled pack is not part-way
    if ($Batch) { $part = @($part | Where-Object { & $isGated $_ }) + @($part | Where-Object { -not (& $isGated $_) } | Select-Object -First $Batch) }   # at most a batch's size of part-way prospects; the rest wait for a later run
    $target = if ($Batch) { $Batch } else { (Read-LaneSettings (Join-Path $LaneDir 'lane.md')).daily_target }
    $working = @($part | Where-Object { -not (& $isGated $_) }).Count
    [pscustomobject]@{ Prospects = $part; NewPicksNeeded = if ($Keys) { 0 } else { [Math]::Max(0, $target - $working) } }
}

function Get-LoopAction {
    # The loop's next move. 'stop' when three runs in a row ended without their closing line or two batches in a row added nothing; 'rest' when the
    # target is met; otherwise 'run'.
    param([int]$DayTotal, [int]$Cap, $LastOutput = $null, [int]$NoProgress = 0, [int]$StallLimit = 2, [int]$BadRuns = 3)   # $LastOutput: $null before any run; a run's output, even empty, is not null
    if ($null -ne $LastOutput) {
        if ("$LastOutput" -notmatch 'Run complete' -and $BadRuns -ge 3) {   # one bad run is retried
            $tail = @("$LastOutput" -split "\r?\n" | Where-Object { $_.Trim() }) | Select-Object -Last 1
            return [pscustomobject]@{ Action = 'stop'; Reason = "the run ended without its closing line: $(if ($tail) { $tail } else { '(no output)' })" }
        }
        if ($NoProgress -ge $StallLimit) { return [pscustomobject]@{ Action = 'stop'; Reason = "$NoProgress batches in a row added nothing" } }
    }
    if ($DayTotal -ge $Cap) { return [pscustomobject]@{ Action = 'rest'; Reason = "the target is met ($DayTotal of $Cap)" } }
    [pscustomobject]@{ Action = 'run'; Reason = "$DayTotal of $Cap" }
}

function Get-HeadlessPrompt([string]$Lane, [int]$Batch) {
    # The loop starts a run only after the previous one has ended, so the new run is the lane's only runner; saying so stops the agent reading the last run's marker or fresh lane writes as a second runner.
    "Run the chain-run skill headless for lane $Lane with a batch of $Batch prospects. You are the lane's only runner: the loop starts one run at a time, so a chain-run.active marker or recent lane writes come from the run that just ended, not a live one; do not stop for them. Work unattended and end with the skill's closing line."
}
function Get-NextWake([datetime]$Now, [int]$Hour = 7) {
    $at = $Now.Date.AddHours($Hour)
    if ($at -gt $Now) { $at } else { $at.AddDays(1) }
}

function Get-RefusedPings($Items, [string[]]$Pinged = @()) {
    # One ping line per refused item not yet pinged; Id is what the caller records as pinged.
    foreach ($i in @($Items)) {
        $id = "$($i.Lane)|$($i.Key)|$($i.Channel)|$($i.Reason)"
        if ($id -notin $Pinged) { [pscustomobject]@{ Id = $id; Text = "$($i.Company): $($i.Channel) refused, $($i.Reason)" } }
    }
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

function Get-GatedFolders([string]$LaneDir) {
    # Prospect folders of the lane's B- companies, the only arm whose items the owner must name.
    $b = @{}
    foreach ($r in Read-Register $LaneDir) { if ($r.hook_arm -ceq 'B-') { $b[(Get-ProspectSlug $r)] = $true } }
    $b
}

function Get-GatedApproved([string]$LaneDir) {
    # B- items (portal answers apart) with an approved row, against HookFirstN. A WhatsApp's further messages count with its first.
    $b = Get-GatedFolders $LaneDir
    $path = Join-Path $LaneDir 'approvals.csv'
    $n = if (Test-Path -LiteralPath $path) {
        @(Import-Csv -LiteralPath $path | Where-Object { $_.decision -eq 'approved' -and $_.item -notlike '*/portal-answers.md' -and $b[($_.item -split '/')[1]] } |
                ForEach-Object { $_.item -replace '(/whatsapp2?)-\d+(\.txt)$', '$1$2' } | Select-Object -Unique).Count
    } else { 0 }
    [pscustomobject]@{ Count = $n; Limit = $script:HookFirstN }
}

function Start-ChainRun {
    # Marks the lane as inside a /chain-run: Add-Approval refuses an unnamed approval without a marker from the last 24 hours.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$RunId)
    Set-Content -LiteralPath (Join-Path $LaneDir 'chain-run.active') -Value $RunId
}

function Clear-ChainRun([string]$LaneDir) {
    # The run is over. Overwriting the marker always works on the synced workspace; deleting it did not always (a deleted marker was still there afterwards), so it is marked ended first and deleted when it can be. Assert-ChainRun refuses an ended marker, and a reader sees "ended", not a live run.
    $m = Join-Path $LaneDir 'chain-run.active'
    if (-not (Test-Path -LiteralPath $m)) { return }
    Set-Content -LiteralPath $m -Value "ended $((Get-Date).ToString('s'))" -ErrorAction Stop
    Remove-Item -LiteralPath $m -ErrorAction SilentlyContinue
}

function Assert-ChainRun([string]$LaneDir) {
    $marker = Join-Path $LaneDir 'chain-run.active'
    if (-not ((Test-Path -LiteralPath $marker) -and (Get-Item -LiteralPath $marker).LastWriteTime -gt (Get-Date).AddHours(-24) -and (Get-Content -LiteralPath $marker -Raw) -notmatch '^ended')) { throw 'Refused: unnamed approvals come only from a /chain-run (it starts with Start-ChainRun). Invoke the chain-run skill for this lane.' }
}
function Add-Approval {
    # -Named says the owner named this item; it may come outside a chain run. Without it a B- item is refused until HookFirstN B- items
    # (portal answers apart) already have an approved row; A and B+ items need no name.
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$ItemPath,
        [Parameter(Mandatory)][ValidateSet('approved', 'rejected')][string]$Decision, [string]$Note = '', [switch]$Named
    )
    if ($Decision -eq 'approved' -and -not $Named) { Assert-ChainRun $LaneDir }
    $ref = Get-ApprovalRef $LaneDir $ItemPath
    if ($Decision -eq 'approved' -and -not $Named) {
        if ((Get-GatedFolders $LaneDir)[($ref.item -split '/')[1]]) {
            $done = (Get-GatedApproved $LaneDir).Count
            if ($done -lt $script:HookFirstN) { throw "B- item '$($ref.item)' needs the owner to name it until $script:HookFirstN B- items are approved ($done so far)." }
        }
    }
    Invoke-WithLaneLock $LaneDir {
        [pscustomobject][ordered]@{ time = (Get-Date).ToString('s'); item = $ref.item; version = $ref.version; decision = $Decision; note = $Note } |
            Export-Csv -LiteralPath (Join-Path $LaneDir 'approvals.csv') -Append -NoTypeInformation -Encoding utf8
    }
}

function Add-HookReviewAnswer {
    # Applies the owner's answer to the lane's hook review (hook-review.csv from Write-HookReview.ps1): 'B yes all',
    # 'B yes except 3, 7' (the rest approved, 3 and 7 rejected), 'B 4: <note>' (a redraft, whatever a yes line says).
    # Every line is checked before anything is written. A number whose content differs from the review is reported changed, not approved.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Reply)
    Assert-ChainRun $LaneDir
    $mapPath = Join-Path $LaneDir 'hook-review.csv'
    if (-not (Test-Path -LiteralPath $mapPath)) { throw 'No hook review for this lane. Build the review batch first.' }
    $map = @{}
    foreach ($r in Import-Csv -LiteralPath $mapPath | Where-Object number) { $map[$r.number] = @($map[$r.number] | Where-Object { $_ }) + $r }
    $yes = $false; $except = @(); $notes = @{}
    foreach ($line in $Reply -split '\r?\n' | Where-Object { $_.Trim() }) {
        if ($line -match '^\s*B\s+yes\s+all\s*$') { $yes = $true }
        elseif ($line -match '^\s*B\s+yes\s+except\s+([\d,\s]+)$') { $yes = $true; $except += $Matches[1] -split '[,\s]+' | Where-Object { $_ } | ForEach-Object { [string][int]$_ } }
        elseif ($line -match '^\s*B\s*(\d+)\s*:\s*(.+)$') { $notes[[string][int]$Matches[1]] = $Matches[2].Trim() }
        else { throw "Not a hook-review answer: '$line'. Use 'B yes all', 'B yes except 3, 7' or 'B 4: <note>'." }
    }
    $unknown = @(@($except) + @($notes.Keys) | Where-Object { -not $map.ContainsKey($_) })
    if ($unknown) { throw "No item B$($unknown -join ', B') in this hook review." }
    $keys = @{}; foreach ($r in Read-Register $LaneDir) { $keys[(Get-ProspectSlug $r)] = $r.key }
    $date = (Get-Date).ToString('yyyy-MM-dd')
    $out = [ordered]@{ Approved = @(); Rejected = @(); Redraft = @(); Changed = @() }
    foreach ($n in $map.Keys | Sort-Object { [int]$_ }) {
        $parts = $map[$n][0].item -split '/'   # prospects/<folder>/outbox/<file>
        $file = $parts[2..($parts.Count - 1)] -join '/'
        $paths = @($map[$n] | ForEach-Object { Join-Path $LaneDir $_.item })
        if ($notes.ContainsKey($n)) {
            foreach ($p in $paths) { Add-Approval $LaneDir -ItemPath $p -Decision rejected -Note "redraft: $($notes[$n])" }
            $out.Redraft += [pscustomobject]@{ number = [int]$n; folder = $parts[1]; file = $file; note = $notes[$n] }
        } elseif (-not $yes) { continue }
        elseif ($n -in $except) {
            foreach ($p in $paths) { Add-Approval $LaneDir -ItemPath $p -Decision rejected -Note "rejected via hook-review $date" }
            $out.Rejected += [int]$n
        } elseif ($map[$n] | Where-Object { -not (Test-Path -LiteralPath (Join-Path $LaneDir $_.item)) -or (Get-ApprovalPrint (Join-Path $LaneDir $_.item)) -ne $_.content }) {
            $out.Changed += [int]$n
        } else {
            foreach ($p in $paths) { Add-Approval $LaneDir -ItemPath $p -Decision approved -Named -Note "named via hook-review $date" }
            $out.Approved += [pscustomobject]@{ number = [int]$n; key = $keys[$parts[1]]; folder = $parts[1]; channel = ((Split-Path $file -Leaf) -replace '^(email|whatsapp|linkedin).*$', '$1'); file = $file }
        }
    }
    [pscustomobject]$out
}

Export-ModuleMember -Function Start-ChainRun, Clear-ChainRun, Get-HeadlessPrompt, Get-ChainBatch, Get-LoopAction, Get-NextWake, Get-RefusedPings, Get-RotationRow, Add-ChainTelemetry, Add-Approval, Add-HookReviewAnswer,Get-ApprovalRef, Get-ApprovalPrint, Get-GatedApproved, Get-GatedFolders
