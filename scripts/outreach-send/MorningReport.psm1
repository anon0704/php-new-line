# The owner's 8:30 morning WhatsApp: what the sender did yesterday and what is waiting (send list U5, R13-R15).
# It reads the send logs and prospect-log.csv, and writes no send-log row, so it never counts toward the daily cap.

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

function Get-MorningReport {
    # Returns the report text for the day before $Now, across every lane.
    param([Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow))
    $day = $Now.Date.AddDays(-1)
    $dayName = $day.ToString('d MMM yyyy', $script:Culture)

    $stamp = Get-RunStamp $WorkspaceDir 'last-run'
    if (-not $stamp -or $stamp -lt $day) {
        return "Outreach report for ${dayName}: the sender did not run. Nothing went out. Check that the PC was on and the scheduled tasks are registered."
    }

    # A lane whose notify switch is per-send or off is left out; with every lane left out there is no report.
    $allLanes = @(Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue)
    $lanes = @($allLanes | Where-Object { (Get-NotifyMode $_.FullName) -in 'daily', 'both' })
    if ($allLanes.Count -and -not $lanes.Count) { return }

    $reached = @{}; $emails = 0; $whatsapps = 0; $followUps = 0; $portal = 0; $replies = 0; $going = 0
    $liRows = $false; $liSent = @{}; $credits = $null; $creditsAt = [datetime]::MinValue
    foreach ($lane in $lanes) {
        foreach ($r in Read-SendLog $lane.FullName 'linkedin') {
            $at = [datetime]$r.time
            if ($at.Date -eq $day) { $liRows = $true; if ($r.result -eq 'sent') { $liSent["$($lane.Name)|$($r.key)|$($r.file)"] = $true } }
            if ($r.result -eq 'sent' -and "$($r.error)" -match 'credits-left:\s*(\d+)' -and $at -ge $creditsAt) { $credits = $Matches[1]; $creditsAt = $at }
        }
        foreach ($ch in $script:Channels) {
            foreach ($r in Read-SendLog $lane.FullName $ch) {
                if ($r.result -ne 'sent' -or ([datetime]$r.time).Date -ne $day) { continue }
                $leaf = Split-Path "$($r.file)" -Leaf
                $isFollowUp = $leaf -match '^email-\d+\.txt$' -or $leaf -eq 'whatsapp2.txt'
                if ($isFollowUp) { $followUps++ } else { $reached["$($lane.Name)|$($r.key)"] = $true }
                switch ($ch) { 'email' { $emails++ } 'whatsapp' { $whatsapps++ } 'portal' { $portal++ } }
            }
        }
        $log = Join-Path $lane.FullName 'prospect-log.csv'
        if (Test-Path -LiteralPath $log) {
            $replies += @(Import-Csv -LiteralPath $log | Where-Object { $_.to -eq 'replied' -and ([datetime]$_.time).Date -eq $day }).Count
        }
        foreach ($q in Read-SendQueue $lane.FullName | Where-Object { $_.channel -in 'email', 'whatsapp' -and ($_.due -as [datetime]).Date -eq $Now.Date }) { $going += Get-RowWeight $lane.FullName $q }
    }

    (@(
        "Outreach report for ${dayName}"
        "Companies reached: $($reached.Count)"
        "Emails sent: $emails"
        "WhatsApps sent: $whatsapps"
        "Follow-ups sent: $followUps (included above)"
        "Portal applications submitted: $portal"
        if ($liRows) { "LinkedIn sent: $($liSent.Count)" }
        if ($liRows -and $null -ne $credits) { "LinkedIn credits left: $credits" }
        "Responses: $replies"
        "Going today: $going of $(Get-DailyCap $Now $WorkspaceDir)"
    ) | Where-Object { $_ }) -join "`n"
}

function Send-MorningReport {
    # Sends the report to OWNER_MOBILE through WAHA; returns the text. Not logged, not counted toward the cap.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body }
    )
    $text = Get-MorningReport -WorkspaceDir $WorkspaceDir -Now $Now
    if (-not $text) { return }
    & $Caller '/api/sendText' @{ chatId = (ConvertTo-ChatId (Get-SendSetting OWNER_MOBILE)); text = $text } | Out-Null
    $text
}

Export-ModuleMember -Function Get-MorningReport, Send-MorningReport, Set-LastRun
