# The 8:30 morning WhatsApp to the report chat: what the sender did yesterday and how many go today (send list U5, R13-R15).
# It reads the send logs and the send queue, and writes no send-log row, so it never counts toward the daily cap.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot 'SendQueue.psm1')

$script:Channels = 'email', 'whatsapp', 'linkedin', 'portal', 'call'
$script:Culture = [Globalization.CultureInfo]::InvariantCulture

function Get-LastRunPath([string]$WorkspaceDir, [string]$Name = 'last-run') { Join-Path $WorkspaceDir $Name }

function Set-LastRun {
    # Stamps the workspace so the report can tell a runner ran: 'last-run' by the sender.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow), [string]$Name = 'last-run')
    Set-Content -LiteralPath (Get-LastRunPath $WorkspaceDir $Name) -Value $Now.ToString('s') -Encoding utf8
}

function Get-RunStamp([string]$WorkspaceDir, [string]$Name) {
    $p = Get-LastRunPath $WorkspaceDir $Name
    if (Test-Path -LiteralPath $p) { ([string](Get-Content -LiteralPath $p -Raw)).Trim() -as [datetime] }
}

function Get-DayLabel([datetime]$Day) {
    # '3 Nov 2026 (Tues)': the owner's day names, so Tues and Thurs rather than Tue and Thu.
    "$($Day.ToString('d MMM yyyy', $script:Culture)) ($(('Sun', 'Mon', 'Tues', 'Wed', 'Thurs', 'Fri', 'Sat')[[int]$Day.DayOfWeek]))"
}

function Get-MorningReport {
    # Returns the report text for the day before $Now, across every lane.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow))
    $day = $Now.Date.AddDays(-1)
    $heading = "*Outreach report for $(Get-DayLabel $day)*"

    $stamp = Get-RunStamp $WorkspaceDir 'last-run'
    if (-not $stamp -or $stamp -lt $day) {
        return "$heading`nThe sender did not run. Nothing went out. Check that the PC was on and the scheduled tasks are registered."
    }

    # A lane whose notify switch is per-send or off is left out; with every lane left out there is no report.
    $allLanes = @(Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue)
    $lanes = @($allLanes | Where-Object { (Get-NotifyMode $_.FullName) -in 'daily', 'both' })
    if ($allLanes.Count -and -not $lanes.Count) { return }

    $reached = @{}; $emails = 0; $whatsapps = 0; $going = 0; $repHuman = 0; $repAuto = 0
    $liRows = $false; $liSent = @{}; $credits = $null; $creditsAt = [datetime]::MinValue
    foreach ($lane in $lanes) {
        foreach ($r in Read-SendLog $lane.FullName 'linkedin') {
            $at = [datetime]$r.time
            if ($at.Date -eq $day) { $liRows = $true; if ($r.result -eq 'sent') { $liSent["$($lane.Name)|$($r.key)|$($r.file)"] = $true } }
            if ($r.result -eq 'sent' -and "$($r.error)" -match 'credits-left:\s*(\d+)' -and $at -ge $creditsAt) { $credits = $Matches[1]; $creditsAt = $at }
        }
        # Yesterday's WhatsApp replies recorded by the reply desk: auto-replies are counted apart from human ones.
        $repFile = Join-Path $lane.FullName 'replies.csv'
        if (Test-Path -LiteralPath $repFile) {
            foreach ($rep in Import-Csv -LiteralPath $repFile | Where-Object { ([datetime]$_.time).Date -eq $day }) { if ($rep.class -eq 'auto') { $repAuto++ } else { $repHuman++ } }
        }
        foreach ($ch in $script:Channels) {
            foreach ($r in Read-SendLog $lane.FullName $ch) {
                if ($r.result -ne 'sent' -or ([datetime]$r.time).Date -ne $day) { continue }
                $leaf = Split-Path "$($r.file)" -Leaf
                if ($leaf -notmatch '^email-\d+\.txt$' -and $leaf -ne 'whatsapp2.txt') { $reached["$($lane.Name)|$($r.key)"] = $true }
                switch ($ch) { 'email' { $emails++ } 'whatsapp' { $whatsapps++ } }
            }
        }
        foreach ($q in Read-SendQueue $lane.FullName | Where-Object { $_.channel -in 'email', 'whatsapp' -and ($_.due -as [datetime]).Date -eq $Now.Date }) { $going += Get-RowWeight $lane.FullName $q }
    }

    @(
        "*Scheduled today, $(Get-DayLabel $Now.Date): $going of $(Get-DailyCap $Now $WorkspaceDir)*"
        ''
        $heading
        "Companies reached: $($reached.Count)"
        "Total Emails + WhatsApp sent = $($emails + $whatsapps)"
        ''
        "* Emails sent: $emails"
        "* WhatsApps sent: $whatsapps"
        if ($repHuman + $repAuto) { "* WhatsApp replies: $repHuman human, $repAuto auto" }
        if ($liRows) { "* LinkedIn sent: $($liSent.Count)" }
        if ($liRows -and $null -ne $credits) { "* LinkedIn credits left: $credits" }
    ) -join "`n"
}

function Send-MorningReport {
    # Sends the report to REPORT_TO (a group id or a mobile), else OWNER_MOBILE when it is unset or not a valid chat, through WAHA; returns the text. Not logged, not counted toward the cap.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [string]$SettingsPath = (Join-Path $HOME '.claude/settings.json'),
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body }
    )
    $text = Get-MorningReport -WorkspaceDir $WorkspaceDir -Now $Now
    if (-not $text) { return }
    $chat = try { ConvertTo-ChatTarget (Get-SendSetting REPORT_TO -SettingsPath $SettingsPath) } catch { ConvertTo-ChatTarget (Get-SendSetting OWNER_MOBILE -SettingsPath $SettingsPath) }
    & $Caller '/api/sendText' @{ chatId = $chat; text = $text } | Out-Null
    $text
}

Export-ModuleMember -Function Get-MorningReport, Send-MorningReport, Set-LastRun
