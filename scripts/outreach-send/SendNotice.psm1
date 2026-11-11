# The per-send notice: one WhatsApp line to the lane's notify_to chat (default OWNER_MOBILE) when a lane's notify switch is per-send or both.
# It reports a result Complete-Send has already recorded, writes no send-log row and never counts toward the daily cap.

Import-Module (Join-Path $PSScriptRoot 'SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot 'Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')

function Get-PackNumber([string]$File) {
    # email-2.txt and whatsapp2.txt are pack item 2; whatsapp-2.txt is message 2 of contact 1; everything else is 1.
    $leaf = if ($File) { Split-Path $File -Leaf }
    if ($leaf -match '^email-(\d+)\.txt$' -or $leaf -match '^whatsapp(\d+)(-\d+)?\.txt$') { [int]$Matches[1] } else { 1 }
}

function Test-NoticeDue([string]$Channel, [string]$Result, [string]$File) {
    if ($Channel -eq 'call') { return $false }
    # A WhatsApp row of several messages gets one notice: the last message's sent, or the message that stopped it.
    if ($Channel -eq 'whatsapp' -and $Result -eq 'sent' -and $File) {
        $first = Join-Path (Split-Path $File -Parent) (Get-WhatsAppContact $File)
        return (Split-Path $File -Leaf) -eq (Split-Path (@(Get-WhatsAppMessages $first)[-1]) -Leaf)
    }
    $true
}

function Get-NoticeChat([string]$LaneDir) {
    # The lane's notify_to: line (a WhatsApp group id or a mobile), else OWNER_MOBILE.
    $m = Select-String -LiteralPath (Join-Path $LaneDir 'lane.md') -Pattern '^\s*notify_to:\s*(\S+)' -ErrorAction SilentlyContinue | Select-Object -First 1
    $to = if ($m) { $m.Matches[0].Groups[1].Value } else { Get-SendSetting OWNER_MOBILE }
    ConvertTo-ChatTarget $to
}

function Get-FailReason([string]$Result, [string]$Message) {
    if ($Message -match 'no LID|numberExists') { 'not on WhatsApp' }
    elseif ($Message -match 'Connection dropped') { 'gateway connection dropped' }
    elseif ($Result -eq 'unknown') { 'timed out, may have gone' }
    else { ($Message -replace '\s+', ' ').Trim() -replace '^(.{60}).+$', '$1' }
}

function Get-ArmSuffix([string]$LaneDir, [string]$Key) {
    # The hook-test arm, read only from the lane register when the lane's test is on; no caller supplies it. Any failure adds nothing.
    try {
        if (-not (Test-HookTest $LaneDir)) { return '' }
        $arm = (Get-HookArms $LaneDir)[$Key]
        if ($arm -in 'A', 'B') { " · arm $arm" } else { '' }
    } catch { '' }
}

function Send-SendNotice {
    param(
        [Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Channel, [Parameter(Mandatory)][string]$Key,
        [Parameter(Mandatory)][string]$Result, [Parameter(Mandatory)]$Last, [string]$Message = '',
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 10 }
    )
    if (-not (Test-NoticeDue $Channel $Result $Last.file)) { return }
    $ws = Split-Path (Split-Path $LaneDir -Parent) -Parent
    $company = try { Get-Company $LaneDir $Key } catch { $null }
    $prospect = if ($company -and $company.name) { $company.name } else { $Key }
    $label = switch ($Result) { 'sent' { 'Sent' } 'failed' { 'Failed' } default { 'Unknown' } }
    $line = "${label}: $(Split-Path $LaneDir -Leaf) · $prospect · $Channel $(Get-PackNumber $Last.file) to $($Last.recipient) · $((Get-SgNow).ToString('HH:mm'))"
    if ($Channel -in 'email', 'whatsapp') { $line += " · $(Get-SentToday $ws) of $(Get-DailyCap -WorkspaceDir $ws) today" }
    $line += Get-ArmSuffix $LaneDir $Key
    if ($Result -ne 'sent' -and ($why = Get-FailReason $Result $Message)) { $line += " · $why" }
    & $Caller '/api/sendText' @{ chatId = (Get-NoticeChat $LaneDir); text = $line } | Out-Null
}

Export-ModuleMember -Function Send-SendNotice
