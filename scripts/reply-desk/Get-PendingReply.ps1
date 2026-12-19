# Prints, as JSON, the one conversation to answer next: their words not yet answered, what we sent since that they have not answered, the whole chat and the prospect's folder. With the visit times free to offer and the owner's own words, if any. Prints NOTHING when there is none.
# -Opinion: an answered one with no second opinion yet, with the chat cut where our answer starts, so the answer already sent is not shown.
param([string]$Chat, [switch]$Opinion, [string]$WorkspaceDir, [string]$Session,
    [scriptblock]$ReadCaller = { param($path, $query) Invoke-WahaGet $path $query })
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
Import-Module (Join-Path $PSScriptRoot 'SecondOpinion.psm1')
Import-Module (Join-Path $PSScriptRoot 'Visit.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
if (-not $Session) { $Session = Get-SendSetting WAHA_SESSION }
$c = if ($Opinion) { Get-OpinionDue $WorkspaceDir | Select-Object -First 1 } else { Get-OpenChat $WorkspaceDir | Where-Object { -not $Chat -or $_.Chat -eq $Chat } | Select-Object -First 1 }
if (-not $c) { 'NOTHING'; return }
$last = $c.Replies[-1]
$cut = [DateTimeOffset]::new([datetime]$last.time, [timespan]::FromHours(8)).ToUnixTimeSeconds()
$all = @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($last.chat))/messages" @{ limit = 5000; downloadMedia = 'false' } | ForEach-Object { $_ } | Sort-Object { [long]$_.timestamp })
$msgs = if (-not $Opinion) { $all } else {
    $first = ($c.Text -split '(?m)^---\s*$')[0].Trim()
    $at = $all | Where-Object { $first -and $_.fromMe -and [long]$_.timestamp -gt $cut -and ("$($_.body)" -replace '\r\n?', "`n").Trim() -ceq $first } | Select-Object -Last 1
    if ($at) { $all[0..($all.IndexOf($at) - 1)] } else { $all | Where-Object { [long]$_.timestamp -le $cut } }
}
$theirs = $msgs | Where-Object { -not $_.fromMe } | Select-Object -Last 1
$now = Get-SgNow
$agreed = Get-Visits $WorkspaceDir | Where-Object { $_.Key -eq $c.Key -and $_.Agreed -and $_.Times[0] -ge $now }
[ordered]@{
    lane = $c.Lane; draft_no = $c.DraftNo; company = (Get-Company $c.LaneDir $c.Key).name; chat = $last.chat; last_msg = $last.msg_id
    folder = Join-Path $c.LaneDir "prospects/$($last.folder)"; now = $now.ToString('dddd yyyy-MM-dd HH:mm')
    visit_agreed = $(if ($agreed -and -not $Opinion) { Format-Visit $agreed.Times[0] }); visit_slots = @(Get-VisitSlots $WorkspaceDir $c.Key $now); owner_said = $c.OwnerSaid
    their_words = @($(if ($Opinion) { $c.Burst | Where-Object { $c.Fresh } } else { $c.New }) | ForEach-Object { "$($_.time) $($_.text)" })
    no_answer_yet = @(Format-Chat ($msgs | Where-Object { $_.fromMe -and [long]$_.timestamp -ge [long]$theirs.timestamp }))
    conversation = @(Format-Chat $msgs)
} | ConvertTo-Json -Depth 4
