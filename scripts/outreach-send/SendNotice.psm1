# The hourly send report: one WhatsApp post to each notify_to chat (default OWNER_MOBILE) for lanes whose notify switch is hourly or both.
# It only reads the send logs and never counts toward the daily cap.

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

function Get-ReportLines([string]$LaneDir, [string]$Since, [string]$Until) {
    # One line per item whose result was logged after $Since and up to $Until, in time order: its latest row in that span. A failure due a retry is left out.
    foreach ($ch in 'email', 'whatsapp', 'linkedin', 'portal') {
        $rows = Read-SendLog $LaneDir $ch | Where-Object { $_.result -in 'sent', 'failed', 'unknown' -and $_.time -gt $Since -and $_.time -le $Until }
        foreach ($g in $rows | Where-Object { Test-NoticeDue $ch $_.result $_.file } | Group-Object key, { if ($ch -eq 'whatsapp') { Get-WhatsAppContact $_.file } else { Get-SendPart $ch $_.file } }) {
            $r = $g.Group[-1]
            if ($r.result -eq 'failed' -and (Get-RetryAt $LaneDir $ch $r.key $r.file $r.error -Now ([datetime]$r.time))) { continue }
            $co = try { Get-Company $LaneDir $r.key } catch { $null }
            $line = "$(Split-Path $LaneDir -Leaf) · $(if ($co -and $co.name) { $co.name } else { $r.key }) · $ch $(Get-PackNumber $r.file) to $($r.recipient) · $(([datetime]$r.time).ToString('HH:mm')) · arm $(if ($co -and (Test-HookArm $co.hook_arm)) { $co.hook_arm } else { 'none' })"
            if ($r.result -ne 'sent') { $line = "$($r.result.ToUpper()): $line · $(Get-FailReason $r.result $r.error)" }
            [pscustomobject]@{ Time = $r.time; Line = $line }
        }
    }
}

function Send-HourlyReport {
    # One post per notify chat listing every send since the last report, with the day's total; nothing when nothing went. A failed post keeps the chat's stamp, so the next hour carries its lines.
    param(
        [Parameter(Mandatory)][string]$WorkspaceDir, [datetime]$Now = (Get-SgNow),
        [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 20 }
    )
    $until = $Now.ToString('s')
    $lanes = Get-ChildItem -LiteralPath (Join-Path $WorkspaceDir 'lanes') -Directory -ErrorAction SilentlyContinue | Where-Object { (Get-NotifyMode $_.FullName) -in 'hourly', 'both' }
    foreach ($chat in $lanes | Group-Object { Get-NoticeChat $_.FullName }) {
        $stamp = Join-Path $WorkspaceDir "hourly-report-$($chat.Name -replace '\D')"
        $since = if (Test-Path -LiteralPath $stamp) { "$(Get-Content -LiteralPath $stamp -Raw)".Trim() } else { $Now.AddHours(-1).ToString('s') }
        $lines = @($chat.Group | ForEach-Object { Get-ReportLines $_.FullName $since $until } | Sort-Object Time)
        if ($lines) {
            $text = "*Sends $(([datetime]$since).ToString('HH:mm')) to $($Now.ToString('HH:mm'))*`n$($lines.Line -join "`n")`n`n*Sent $(Get-SentToday $WorkspaceDir)/$(Get-DailyCap -WorkspaceDir $WorkspaceDir) today*"
            & $Caller '/api/sendText' @{ chatId = $chat.Name; text = $text } | Out-Null
        }
        Set-Content -LiteralPath $stamp -Value $until
    }
}

Export-ModuleMember -Function Send-HourlyReport, Get-NoticeChat