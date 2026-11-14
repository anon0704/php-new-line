# The WhatsApp reply desk: captures replies to sent messages, records and classifies them, and syncs prospect status.
# It writes only replies.csv, reply-pings.csv and do-not-contact.csv in a lane, and changes status only through Set-ProspectStatus.
# Replies live in the workspace, never in git. Nothing here sends a reply.

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyClass.psm1')

$script:PageSize = 100
$script:MaxPages = 30
$script:ReplyColumns = 'time', 'key', 'folder', 'number', 'chat', 'msg_id', 'text', 'class'
$script:Stamp = 'reply-desk-last-run'
$script:Sweep = 'reply-desk-last-sweep'

function Get-ReplyFiles([string]$LaneDir) {
    [pscustomobject]@{ Replies = Join-Path $LaneDir 'replies.csv'; Pings = Join-Path $LaneDir 'reply-pings.csv'; DoNotContact = Join-Path $LaneDir 'do-not-contact.csv' }
}

function Get-Digits([string]$Text) { $Text -replace '\D', '' }

function ConvertTo-Epoch([datetime]$SgTime) { [long]([datetimeoffset]::new($SgTime.AddHours(-8), [timespan]::Zero)).ToUnixTimeSeconds() }

function Read-Csv([string]$Path) { if (Test-Path -LiteralPath $Path) { @(Import-Csv -LiteralPath $Path) } else { @() } }

function Get-WorkspaceStamp([string]$WorkspaceDir, [string]$Name) {
    $p = Join-Path $WorkspaceDir $Name
    if (Test-Path -LiteralPath $p) { ([string](Get-Content -LiteralPath $p -Raw)).Trim() }
}

function Read-Messages {
    # A chat's messages, paged until a page holds a recorded id or is short. $Seen is a hashtable of recorded ids.
    param([scriptblock]$Caller, [string]$Session, [string]$ChatId, [hashtable]$Seen)
    $all = @()
    for ($page = 0; $page -lt $script:MaxPages; $page++) {
        $got = @(& $Caller "/api/$Session/chats/$([uri]::EscapeDataString($ChatId))/messages" @{ limit = $script:PageSize; offset = $page * $script:PageSize; downloadMedia = 'false' } | ForEach-Object { $_ })
        $all += $got
        if ($got.Count -lt $script:PageSize -or ($got | Where-Object { $Seen.ContainsKey([string]$_.id) })) { break }
    }
    $all
}

function Get-LidMap([scriptblock]$Caller, [string]$Session) {
    # Phone digits -> linked chat id, from the gateway's lids list. An unavailable list means the phone chat alone is read.
    $map = @{}
    try {
        foreach ($x in @(& $Caller "/api/$Session/lids" @{ limit = 5000 } | ForEach-Object { $_ })) {
            $d = Get-Digits ([string]$x.pn); if ($d -and $x.lid) { $map[$d] = [string]$x.lid }
        }
    } catch { }
    $map
}

function Get-MessagedProspects([string]$LaneDir) {
    # One entry per prospect with a sent WhatsApp: key, folder, number digits and the time of its first send.
    $byKey = [ordered]@{}
    foreach ($r in Read-SendLog $LaneDir 'whatsapp') {
        if ($r.result -ne 'sent' -or -not $r.recipient) { continue }
        $k = "$($r.key)|$(Get-Digits $r.recipient)"
        if (-not $byKey.Contains($k)) { $byKey[$k] = [pscustomobject]@{ Key = $r.key; Folder = $r.folder; Number = (Get-Digits $r.recipient); FirstSend = [datetime]$r.time } }
    }
    @($byKey.Values)
}

function Sync-ReplyStatus {
    # Moves each prospect with a human reply from sent to replied, through Set-ProspectStatus and with no positive flag. A busy lane lock leaves it for the next run.
    param([string]$LaneDir)
    $human = Read-Csv (Get-ReplyFiles $LaneDir).Replies | Where-Object { Test-HumanReplyClass $_.class } | Group-Object key
    foreach ($g in $human) {
        $co = Get-Company $LaneDir $g.Name
        if ($co -and $co.status -eq 'sent') {
            try { Set-ProspectStatus -LaneDir $LaneDir -Key $g.Name -To replied -Actor 'reply-desk' -Reason 'whatsapp reply' } catch { }
        }
    }
}

function Invoke-ReplyCapture {
    # Reads new replies for every lane with a reply_owner and records them; returns the counts and the new reply rows.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir,
        [scriptblock]$Caller = { param($path, $query) Invoke-WahaGet $path $query },
        [string]$Session = (Get-SendSetting WAHA_SESSION),
        [datetime]$Now = (Get-SgNow)
    )
    $nowEpoch = ConvertTo-Epoch $Now
    $lastRun = Get-WorkspaceStamp $WorkspaceDir $script:Stamp
    $sweep = (Get-WorkspaceStamp $WorkspaceDir $script:Sweep) -ne $Now.ToString('yyyy-MM-dd')
    $full = $sweep -or -not $lastRun
    $listed = @{}; $lids = @{}
    $out = [pscustomobject]@{ New = 0; Errors = 0; Rows = @() }
    try {
        foreach ($c in @(& $Caller "/api/$Session/chats" @{ limit = 5000 } | ForEach-Object { $_ })) { $listed[[string]$c.id] = [long]$c.conversationTimestamp }
        $lids = Get-LidMap $Caller $Session
    } catch { $out.Errors++; $full = $true }

    foreach ($lane in Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue) {
        $dir = $lane.FullName
        if (-not (Get-ReplyOwner $dir)) { continue }
        $files = Get-ReplyFiles $dir
        $seen = @{}; foreach ($r in Read-Csv $files.Replies) { $seen[$r.msg_id] = $true }
        foreach ($p in Get-MessagedProspects $dir) {
            $first = ConvertTo-Epoch $p.FirstSend
            $ids = @("$($p.Number)@c.us"); if ($lids.ContainsKey($p.Number)) { $ids += $lids[$p.Number] }
            foreach ($id in $ids) {
                if (-not $full -and -not ($listed.ContainsKey($id) -and $listed[$id] -gt [long]$lastRun - 60)) { continue }
                try { $msgs = Read-Messages $Caller $Session $id $seen } catch { $out.Errors++; continue }
                foreach ($m in $msgs) {
                    if ($m.fromMe -or [long]$m.timestamp -lt $first - 3600 -or $seen.ContainsKey([string]$m.id)) { continue }
                    $class = Get-ReplyClass ([string]$m.body)
                    $at = ([datetimeoffset]::FromUnixTimeSeconds([long]$m.timestamp)).ToOffset([timespan]::FromHours(8)).ToString('s')
                    $row = [pscustomobject][ordered]@{ time = $at; key = $p.Key; folder = $p.Folder; number = $p.Number; chat = $id; msg_id = [string]$m.id; text = (([string]$m.body) -replace '\s+', ' ').Trim(); class = $class }
                    $row | Export-Csv -LiteralPath $files.Replies -Append -NoTypeInformation -Encoding utf8
                    $seen[[string]$m.id] = $true
                    if ($class -eq 'stop') { [pscustomobject]@{ time = $at; key = $p.Key; number = $p.Number; msg_id = [string]$m.id } | Export-Csv -LiteralPath $files.DoNotContact -Append -NoTypeInformation -Encoding utf8 }
                    $out.New++; $out.Rows += $row
                }
            }
        }
        Sync-ReplyStatus $dir
    }
    Set-Content -LiteralPath (Join-Path $WorkspaceDir $script:Stamp) -Value $nowEpoch -Encoding utf8
    if ($sweep) { Set-Content -LiteralPath (Join-Path $WorkspaceDir $script:Sweep) -Value $Now.ToString('yyyy-MM-dd') -Encoding utf8 }
    $out
}

Export-ModuleMember -Function Invoke-ReplyCapture, Get-ReplyFiles
