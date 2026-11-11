# Writes a hook-test lane's arm-B review file (<workspace>/working/hook-review-<lane>.md, for the owner to read) and its
# number map (<lane>/hook-review.csv: number, item, version, content print, listed date; no text). Returns counts,
# numbers, companies and channels only, never message text; callers never open the review file. With the hook test off it writes only the empty map.
param([Parameter(Mandatory)][string]$LaneDir)
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\chain\Chain.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1') -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1') -DisableNameChecking

$dropDays = 7   # an item listed this long at the same content without an answer drops off, reported once
$lane = Split-Path $LaneDir -Leaf
$mdPath = Join-Path (Split-Path (Split-Path $LaneDir -Parent) -Parent) "working/hook-review-$lane.md"
$mapPath = Join-Path $LaneDir 'hook-review.csv'
$approved = Get-ArmBApproved $LaneDir
$pause = Get-HookPause $LaneDir
$out = [ordered]@{ Path = $mdPath; Listed = 0; Changed = 0; Approved = $approved.Count; FirstN = $approved.Limit; Incidents = $pause.Count; PauseAt = $pause.Limit
    Paused = $pause.Paused; Items = @(); Dropped = @(); MissingFact = @() }
if (-not (Test-HookTest $LaneDir)) { Set-Content -LiteralPath $mapPath -Value '"number","item","version","content","listed"' -Encoding utf8; return [pscustomobject]$out }

$today = (Get-Date).ToString('yyyy-MM-dd')
$prev = @{}
if (Test-Path -LiteralPath $mapPath) { foreach ($m in Import-Csv -LiteralPath $mapPath) { $prev[$m.item] = $m } }
$latest = Get-LatestApprovals $LaneDir
$rows = [Collections.Generic.List[object]]::new()
$blocks = [Collections.Generic.List[string]]::new()
$fence = '~~~~'
$gated = Get-ArmBFolders $LaneDir
foreach ($co in Read-Register $LaneDir | Where-Object { $_.hook_arm -eq 'B' -and $_.status -eq 'pack-ready' -and $gated[(Get-ProspectSlug $_)] }) {
    $folder = Get-ProspectSlug $co
    $dir = Join-Path $LaneDir "prospects/$folder"
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'outbox'))) { continue }
    $case = Join-Path $dir 'selling-case.md'
    $fact = if (Test-Path -LiteralPath $case) { Select-String -LiteralPath $case -Pattern '^\s*Hook fact:\s*(.+?)\s+Source:\s*(\S+)' | Select-Object -First 1 }
    # One item per outbox file; a WhatsApp's further messages (whatsapp-2.txt ...) go with its first.
    $firsts = Get-ChildItem -LiteralPath (Join-Path $dir 'outbox') -File -Filter '*.txt' | Where-Object { $_.Name -match '^(email|whatsapp|linkedin)' -and $_.Name -notmatch '^whatsapp2?-\d+\.txt$' } | Sort-Object Name
    foreach ($f in $firsts) {
        $channel = $f.Name -replace '^(email|whatsapp|linkedin).*$', '$1'
        if ($channel -eq 'whatsapp' -and $pause.Paused) { continue }
        $item = [pscustomobject]@{ key = $co.key; folder = $folder; channel = $channel; file = "outbox/$($f.Name)" }
        if (-not (Get-UnapprovedItems -LaneDir $LaneDir -Items $item)) { continue }
        $paths = if ($channel -eq 'whatsapp') { Get-WhatsAppMessages $f.FullName } else { @($f.FullName) }
        $refs = foreach ($p in $paths) {
            $ref = Get-ApprovalRef $LaneDir $p
            [pscustomobject]@{ Path = $p; item = $ref.item; version = $ref.version; content = (Get-ApprovalPrint $p); last = $latest[$ref.item]; before = $prev[$ref.item] }
        }
        # A plain rejection is final; a redraft request waits until its file changes.
        $rejected = @($refs | Where-Object { $_.last.decision -eq 'rejected' })
        if ($rejected | Where-Object { $_.last.note -notlike 'redraft:*' }) { continue }
        if ($rejected -and -not ($rejected | Where-Object { $_.last.version -ne $_.version })) { continue }
        $changed = [bool]($refs | Where-Object { ($_.before -and $_.before.content -ne $_.content) -or ($_.last -and $_.last.version -ne $_.version) })
        $same = -not ($refs | Where-Object { -not $_.before -or $_.before.content -ne $_.content })
        $listed = if ($same) { $refs[0].before.listed } else { $today }
        $number = ''
        if (([datetime]$today - [datetime]$listed).TotalDays -gt $dropDays) {
            if ($refs[0].before.number) { $out.Dropped += [pscustomobject]@{ company = $co.name; channel = $channel } }
        } else {
            $number = [string]($out.Listed + 1)
            $out.Listed++
            if ($changed) { $out.Changed++ }
            $out.Items += [pscustomobject]@{ number = [int]$number; company = $co.name; channel = $channel; changed = $changed }
            if (-not $fact -and $co.name -notin $out.MissingFact) { $out.MissingFact += $co.name }
            $hook = ((Read-Outbox $refs[0].Path).Body -split "`n" | Where-Object { $_.Trim() } | Select-Object -First 1)
            $blocks.Add("## B$number - $($co.name) - $channel - $(($refs.version) -join ', ')$(if ($changed) { ' - changed - re-approve' })")
            $blocks.Add('')
            $blocks.Add("**$($hook.Trim())**")
            $blocks.Add('')
            $blocks.Add($(if ($fact) { "Hook fact: $($fact.Matches[0].Groups[1].Value) Source: $($fact.Matches[0].Groups[2].Value)" } else { 'Hook fact: missing' }))
            foreach ($x in $refs) { $blocks.Add(''); $blocks.Add("$fence text"); $blocks.Add((Get-Content -LiteralPath $x.Path -Raw -Encoding utf8).TrimEnd()); $blocks.Add($fence) }
            $blocks.Add('')
        }
        foreach ($x in $refs) { $rows.Add([pscustomobject][ordered]@{ number = $number; item = $x.item; version = $x.version; content = $x.content; listed = $listed }) }
    }
}

$head = @("# Hook review: $lane", '',
    "Arm-B items approved: $($approved.Count) of $($approved.Limit).$(if ($approved.Count -ge $approved.Limit) { ' The first 50 are reached; this review continues until you say stop.' })",
    "Arm-B WhatsApp incidents: $($pause.Count) of $($pause.Limit).$(if ($pause.Paused) { ' Arm-B WhatsApps are paused and not listed.' })", '',
    $(if ($out.Listed) { 'Reply in chat: `B yes all`, `B yes except 3, 7` (approves the rest, rejects 3 and 7), or `B 4: <what to change>` (redraft).' } else { 'Nothing to review.' }), '')
New-Item -ItemType Directory -Force (Split-Path $mdPath -Parent) | Out-Null
[IO.File]::WriteAllText($mdPath, (($head + $blocks) -join "`n"), [Text.UTF8Encoding]::new($false))
if ($rows.Count) { $rows | Export-Csv -LiteralPath $mapPath -NoTypeInformation -Encoding utf8 }
else { Set-Content -LiteralPath $mapPath -Value '"number","item","version","content","listed"' -Encoding utf8 }
[pscustomobject]$out
