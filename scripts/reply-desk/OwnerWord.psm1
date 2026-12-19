# What the desk asks the owner on their own WhatsApp (OWNER_MOBILE) and what it does with the answer: send, skip, or their words for a new answer.
# An answer they approve is added to the list in the workspace's rules/messaging.md, "What a reply may answer".
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\outreach-send\Send-WhatsApp.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')
Import-Module (Join-Path $PSScriptRoot 'Visit.psm1')

$script:Stamp = 'owner-word-last'

function Get-OwnerChat { ConvertTo-ChatId (Get-SendSetting OWNER_MOBILE) }

function Receive-OwnerWord([string]$WorkspaceDir, [scriptblock]$ReadCaller, [scriptblock]$PostCaller, [scriptblock]$Finisher, [string]$Session, [datetime]$Now) {
    # Reads the owner's messages since the last one handled, once they have stopped typing for a minute, and acts on each draft they name.
    $live = @(Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Action -eq 'SEND' -and [datetime]$_.Time -gt $Now.AddDays(-14) -and ($_.Status -eq 'held' -or ($_.Status -eq 'sent' -and $_.Told)) })
    if (-not $live) { return }
    $chat = Get-OwnerChat
    $say = { param($t) & $PostCaller '/api/sendText' @{ chatId = $chat; text = $t } | Out-Null }
    $epoch = { param($t) [DateTimeOffset]::new([datetime]$t, [timespan]::FromHours(8)).ToUnixTimeSeconds() }
    $stamp = Join-Path $WorkspaceDir $script:Stamp
    $since = if (Test-Path -LiteralPath $stamp) { [long](Get-Content -LiteralPath $stamp -Raw) } else { ($live | ForEach-Object { & $epoch $_.Time } | Measure-Object -Minimum).Minimum }
    $digits = $chat -replace '\D'
    $lid = & $ReadCaller "/api/$Session/lids" @{ limit = 5000 } | ForEach-Object { $_ } | Where-Object { ("$($_.pn)" -replace '\D') -eq $digits } | Select-Object -First 1
    $new = @(foreach ($id in @($chat) + @($lid.lid | Where-Object { $_ })) {
            & $ReadCaller "/api/$Session/chats/$([uri]::EscapeDataString($id))/messages" @{ limit = 30; downloadMedia = 'false' } | ForEach-Object { $_ } | Where-Object { -not $_.fromMe -and [long]$_.timestamp -gt $since }
        }) | Sort-Object { [long]$_.timestamp }, { "$($_.body)" } -Unique
    if (-not $new -or [long]@($new)[-1].timestamp -gt (& $epoch $Now) - 60) { return }
    Set-Content -LiteralPath $stamp -Value ([long]@($new)[-1].timestamp) -Encoding utf8   # before acting, so no word is acted on twice

    $said = [ordered]@{}; $to = $null
    foreach ($m in $new) {
        $body = "$($m.body)".Trim(); $held = @($live | Where-Object { $_.Status -eq 'held' -and (& $epoch $_.Time) -lt [long]$m.timestamp })
        if ($body -match '(?s)^\W*([A-Za-z]\d+)\b[\s:,.-]*(.*)$') {
            $label = $Matches[1].ToUpper(); $body = $Matches[2]; $to = $live | Where-Object { (Get-DraftLabel $_) -eq $label } | Select-Object -Last 1
            if (-not $to) { & $say "$label is not waiting for you."; continue }
        } elseif (-not $to) {
            if ($held.Count -eq 1) { $to = $held[0] }
            elseif ($held) { & $say "Which one? Start with its number: $(($held | ForEach-Object { "*$(Get-DraftLabel $_)* $($_.Company)" }) -join ', ')."; continue }
            else { continue }
        }
        $k = Get-DraftLabel $to; $said[$k] = @{ Draft = $to; Words = (@($said[$k].Words, $body) | Where-Object { $_ }) -join "`n" }
    }
    foreach ($k in $said.Keys) {
        $d = $said[$k].Draft; $words = "$($said[$k].Words)"
        $result = try {
            switch -Regex ($words.ToLower() -replace '[^a-z ]' -replace '\s+', ' ' -replace '^ | $|please') {
                '^((yes )?send( it)?|yes|go ahead) ?$' { if ($d.Status -eq 'held') { "$(& $Finisher $d.Lane $d.DraftNo)" -replace '^draft \d+: ' } else { 'that answer already went' }; break }
                '^(skip( it)?|no|ignore) ?$' { if ($d.Status -eq 'held') { Set-ReplyDraft $d.LaneDir $d.DraftNo @{ status = 'skipped' }; 'nothing will be sent' } else { 'that answer already went' }; break }
                '^(ok|okay|noted|thanks|thank you|)$' { if ($d.Status -eq 'held') { "say *$k send*, *$k skip*, or *$k* and your answer" }; break }
                default { Set-ReplyDraft $d.LaneDir $d.DraftNo @{ status = 'taught'; owner_said = $words }; 'got it. I will word it, have it reviewed and send it' }
            }
        } catch { "not done. $($_.Exception.Message)" }
        if ($result) { & $say "*$k* $($d.Company): $result" }
    }
}

function Send-VisitMessage([string]$To, [string]$Text, [string]$Account) {
    # From the owner-services WhatsApp account in the lane's visit_from, so the answer reaches the owner's own phone; with none, from the outreach number.
    if (-not $Account) { Invoke-Waha '/api/sendText' @{ chatId = $To; text = $Text } -TimeoutSec 60 | Out-Null; return }
    $cli = Join-Path ((git -C $PSScriptRoot worktree list --porcelain | Select-Object -First 1) -replace '^worktree ') '../owner-services/whatsapp/cli.ps1'
    $file = New-TemporaryFile
    try {
        Set-Content -LiteralPath $file -Value $Text -Encoding utf8NoBOM -NoNewline
        $out = pwsh -NoProfile -File $cli send-text --account $Account --chat-id $To --text-file "$file" --confirm 2>&1
        if ($LASTEXITCODE) { throw "owner-services did not send: $out" }
    } finally { Remove-Item -LiteralPath $file }
}

function Add-LearnedAnswer([string]$WorkspaceDir, [string]$Learn, [datetime]$Now) {
    # Adds "Topic: answer" as the last line of the list, through a temp file; an answer already there is not added twice.
    $p = Join-Path $WorkspaceDir 'rules/messaging.md'
    $text = [IO.File]::ReadAllText($p); $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $topic, $answer = $Learn -split ':\s*', 2
    $line = "- **${topic}:** $answer"
    $m = [regex]::Match($text, '(?ms)^### What a reply may answer\s*$.*?(?=^#{1,3} |\z)')
    if (-not $m.Success) { throw 'rules/messaging.md has no "What a reply may answer" section.' }
    if ($m.Value.Contains($line)) { return }
    $new = $text.Remove($m.Index, $m.Length).Insert($m.Index, $m.Value.TrimEnd() + "$nl$line (owner, $($Now.ToString('d MMMM yyyy')))$nl$nl")
    [IO.File]::WriteAllText("$p.tmp", $new); Move-Item -LiteralPath "$p.tmp" -Destination $p -Force
}

function Complete-OwnerWork($Drafts, [string]$WorkspaceDir, [scriptblock]$PostCaller, [scriptblock]$HostCaller, [datetime]$Now) {
    # For each answer that went: adds what it taught to the rules, and asks the person who attends about the visit, telling the owner both.
    $say = { param($t) & $PostCaller '/api/sendText' @{ chatId = (Get-OwnerChat); text = $t } | Out-Null }
    foreach ($d in $Drafts | Where-Object { $_.Status -eq 'sent' -and $_.Learn }) {
        try {
            Add-LearnedAnswer $WorkspaceDir $d.Learn $Now; Set-ReplyDraft $d.LaneDir $d.DraftNo @{ learn = '' }
            & $say "*Added to the reply rules*, so I can answer this myself next time:`n$($d.Learn)"
        } catch { Write-Warning "Learning from draft $($d.DraftNo): $_" }
    }
    foreach ($d in $Drafts | Where-Object { $_.Status -eq 'sent' -and $_.About -and $_.Told -ne 'yes' }) {
        $who = Get-VisitHost $d.LaneDir; $k = Get-DraftLabel $d; $tries = [int]$d.Told
        $earlier = Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Key -eq $d.Key -and $_.Told -eq 'yes' -and $_.Visit -and $_.Visit -ne $d.Visit } | Select-Object -Last 1
        $text = Format-VisitNotice $d $(if ($who) { $who.Name } else { 'there' }) $earlier.Visit
        $asked = $false
        if ($who -and $tries -lt 3) {
            Set-ReplyDraft $d.LaneDir $d.DraftNo @{ told = $tries + 1 }   # counted first, so a crash can never message them for ever
            try { & $HostCaller (ConvertTo-ChatId $who.Mobile) $text $who.From | Out-Null; $asked = $true } catch { Write-Warning "Visit message for draft $($d.DraftNo): $_"; continue }
        }
        Set-ReplyDraft $d.LaneDir $d.DraftNo @{ told = 'yes' }
        $head = if ($asked) { "*Sent to $($who.Name)$(if ($who.From) { ' from your number' }):*" } else { '*A prospect wants to meet. I could not message the person who attends; please forward this:*' }
        try { & $say "$head`n`n$text`n`nIf the time does not work, reply here: *$k* and what to tell them, like `"$k not free, offer two other times`"." } catch { Write-Warning "Visit copy for draft $($d.DraftNo): $_" }
    }
}

Export-ModuleMember -Function Get-OwnerChat, Send-VisitMessage, Receive-OwnerWord, Add-LearnedAnswer, Complete-OwnerWork
