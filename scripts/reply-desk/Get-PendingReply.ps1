# Prints, as JSON, the one conversation to answer next: their words, the whole chat and the prospect's folder. With the visit times free to offer and the owner's own words, if any. Prints NOTHING when there is none.
# -Opinion: an answered one with no second opinion yet, with the chat cut at their message so the answer already sent is not shown.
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
$msgs = @(& $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($last.chat))/messages" @{ limit = 5000; downloadMedia = 'false' } | ForEach-Object { $_ } | Where-Object { -not $Opinion -or [long]$_.timestamp -le $cut } | Sort-Object { [long]$_.timestamp })
$now = Get-SgNow
$agreed = Get-Visits $WorkspaceDir | Where-Object { $_.Key -eq $c.Key -and $_.Agreed -and $_.Times[0] -ge $now }
[ordered]@{
    lane = $c.Lane; draft_no = $c.DraftNo; company = (Get-Company $c.LaneDir $c.Key).name; chat = $last.chat; last_msg = $last.msg_id
    folder = Join-Path $c.LaneDir "prospects/$($last.folder)"; now = $now.ToString('dddd yyyy-MM-dd HH:mm')
    visit_agreed = $(if ($agreed -and -not $Opinion) { Format-Visit $agreed.Times[0] }); visit_slots = @(Get-VisitSlots $WorkspaceDir $c.Key $now); owner_said = $c.OwnerSaid
    their_words = @($c.Replies | ForEach-Object { "$($_.time) $($_.text)" })
    conversation = @($msgs | ForEach-Object { "$([DateTimeOffset]::FromUnixTimeSeconds([long]$_.timestamp).ToOffset([timespan]::FromHours(8)).ToString('yyyy-MM-dd HH:mm')) $(if ($_.fromMe) { 'US' } else { 'THEM' }): $(if ($_.hasMedia) { '[picture, voice note or file] ' })$($_.body)" })
} | ConvertTo-Json -Depth 4
