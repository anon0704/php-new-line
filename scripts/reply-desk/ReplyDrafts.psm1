# reply-drafts.csv in a lane: every write holds the lane's reply-drafts.lock and goes through a temp file and a move.
# Written only by the reply-draft skill (through these functions) and Send-ReplyDraft.ps1.

$script:Columns = 'time', 'key', 'msg_id', 'draft_no', 'action', 'status', 'text', 'post_ids'
$script:Held = @{}

function Invoke-WithReplyDraftLock([string]$LaneDir, [scriptblock]$Body, [int]$Seconds = 60) {
    # A caller already holding the lock may call another writer: it is not taken twice.
    $path = Join-Path $LaneDir 'reply-drafts.lock'
    if ($script:Held[$path]) { return & $Body }
    $deadline = (Get-Date).AddSeconds($Seconds)
    while ($true) {
        try { $fs = [IO.File]::Open($path, 'OpenOrCreate', 'ReadWrite', 'None'); break }
        catch [IO.IOException] { if ((Get-Date) -gt $deadline) { throw 'Another run is holding reply-drafts.lock.' }; Start-Sleep -Milliseconds 200 }
    }
    $script:Held[$path] = $true
    try { & $Body } finally { $script:Held.Remove($path); $fs.Dispose() }
}

function Read-ReplyDrafts([string]$LaneDir) {
    $p = Join-Path $LaneDir 'reply-drafts.csv'
    if (Test-Path -LiteralPath $p) { @(Import-Csv -LiteralPath $p) } else { @() }
}

function Write-ReplyDrafts([string]$LaneDir, $Rows) {
    $p = Join-Path $LaneDir 'reply-drafts.csv'; $tmp = "$p.tmp"
    @($Rows | Select-Object $script:Columns) | Export-Csv -LiteralPath $tmp -Encoding utf8
    Move-Item -LiteralPath $tmp -Destination $p -Force
}

function Add-ReplyDraftRows {
    # Appends rows (objects or hashtables with the reply-drafts.csv columns) under the lock.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)]$Rows, [int]$LockSeconds = 60)
    Invoke-WithReplyDraftLock $LaneDir { Write-ReplyDrafts $LaneDir (@(Read-ReplyDrafts $LaneDir) + @($Rows | ForEach-Object { [pscustomobject]$_ })) } $LockSeconds
}

function Set-ReplyDraftStatus {
    # Sets status (and time) on every row of one draft, under the lock.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][int]$DraftNo, [Parameter(Mandatory)][string]$Status, [string]$Time = (Get-Date).ToString('s'))
    Invoke-WithReplyDraftLock $LaneDir {
        $all = Read-ReplyDrafts $LaneDir
        foreach ($r in $all | Where-Object { [int]$_.draft_no -eq $DraftNo }) { $r.status = $Status; $r.time = $Time }
        Write-ReplyDrafts $LaneDir $all
    }
}

function Get-CleanStreak([string]$LaneDir) {
    # Trial count: sent SEND drafts after the number in the lane's reply-trial-start, in order; a draft whose text changed resets it.
    $f = Join-Path $LaneDir 'reply-trial-start'
    $start = 0; if (Test-Path -LiteralPath $f) { [void][int]::TryParse("$(Get-Content -LiteralPath $f -Raw)".Trim(), [ref]$start) }
    $streak = 0
    foreach ($g in Read-ReplyDrafts $LaneDir | Where-Object { $_.action -eq 'SEND' -and [int]$_.draft_no -gt $start } | Group-Object { [int]$_.draft_no } | Sort-Object { [int]$_.Name }) {
        if ($g.Group[-1].status -ne 'sent') { continue }
        if (@($g.Group.text | Sort-Object -Unique).Count -eq 1) { $streak++ } else { $streak = 0 }
    }
    $streak
}

function Test-AutoSendReady([string]$LaneDir) { (Get-CleanStreak $LaneDir) -ge 10 }

Export-ModuleMember -Function Invoke-WithReplyDraftLock, Read-ReplyDrafts, Add-ReplyDraftRows, Set-ReplyDraftStatus, Get-CleanStreak, Test-AutoSendReady
