# Step 1, -Action and -Text: saves a blind second answer, then prints what was actually sent.
# Step 2, -Verdict and -Why: records the judgement; 'material' posts both versions to the lane's notify_to chat, once.
param(
    [Parameter(Mandatory)][string]$Lane, [Parameter(Mandatory)][int]$DraftNo,
    [ValidateSet('SEND', 'SKIP')][string]$Action, [string]$Text,
    [ValidateSet('same', 'material')][string]$Verdict, [string]$Why, [string]$WorkspaceDir,
    [scriptblock]$Caller = { param($path, $body) Invoke-Waha $path $body -TimeoutSec 20 }
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendNotice.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
Import-Module (Join-Path $PSScriptRoot 'SecondOpinion.psm1')
if (-not $WorkspaceDir) { $WorkspaceDir = Get-SendSetting WORKSPACE_DIR }
$d = Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Lane -eq $Lane -and $_.DraftNo -eq $DraftNo }
if (-not $d) { throw "Draft $DraftNo is not in lane $Lane." }
$mine = Read-Opinions $d.LaneDir | Where-Object { [int]$_.draft_no -eq $DraftNo }
if ($mine.verdict) { 'Already judged.'; return }
if (-not $Verdict) {
    if (-not $Action) { throw 'Give -Action and -Text, or -Verdict.' }
    Set-Opinion $d.LaneDir $DraftNo @{ action = $Action; text = ($Text -replace '\s*\|\|\|\s*', "`n---`n") }
    "What went: $($d.Action)`n$($d.Text)"; return
}
if (-not $mine) { throw 'Save your own answer first.' }
if ($Verdict -eq 'material') {
    $mineText = if ($mine.action -eq 'SKIP') { 'No reply.' } else { $mine.text -replace '(?m)^---\r?\n' }
    $sent = if ($d.Action -eq 'SKIP') { "*We did not reply* ($(([datetime]$d.Time).ToString('d MMM HH:mm')))" }
    $body = "*You might want to change this reply: $($d.Lane) · $($d.Company)*`n`n$(Format-Exchange $d 'What went out')$(if ($sent) { "`n`n$sent" })`n`n*What I would have sent*`n$mineText`n`n*Why it matters:* $Why"
    & $Caller '/api/sendText' @{ chatId = (Get-NoticeChat $d.LaneDir); text = $body } | Out-Null
}
Set-Opinion $d.LaneDir $DraftNo @{ verdict = $Verdict; why = $Why }
"Saved: $Verdict."
