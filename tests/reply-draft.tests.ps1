# Tests for scripts/reply-desk/Send-ReplyDraft.ps1 with a mocked gateway. Invented prospects; nothing real is read or sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$send = Join-Path $PSScriptRoot '..\scripts\reply-desk\Send-ReplyDraft.ps1'

function New-DraftLane {
    $ws = New-TestLane
    $lane = Join-Path $ws 'lanes/a'; New-Item -ItemType Directory $lane -Force | Out-Null
    @(
        [pscustomobject]@{ time = '2026-11-10T10:00:00'; key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h1'; text = 'What is this about?'; class = 'context' }
        [pscustomobject]@{ time = '2026-11-10T10:00:00'; key = 'K2'; folder = 'f2'; number = '6591110002'; chat = '222@lid'; msg_id = 'h2'; text = 'Who are you?'; class = 'context' }
        [pscustomobject]@{ time = '2026-11-10T10:00:00'; key = 'K3'; folder = 'f3'; number = '6591110003'; chat = '6591110003@c.us'; msg_id = 'h3'; text = 'Hi'; class = 'interest' }
        [pscustomobject]@{ time = '2026-11-10T11:00:00'; key = 'K3'; folder = 'f3'; number = '6591110004'; chat = '6591110004@c.us'; msg_id = 'h4'; text = 'Hello'; class = 'interest' }
    ) | Export-Csv "$lane/replies.csv" -Encoding utf8
    $d = { param($no, $key, $id, $action, $status, $text) [pscustomobject]@{ time = '2026-11-11T09:00:00'; key = $key; msg_id = $id; draft_no = $no; action = $action; status = $status; text = $text; post_ids = '' } }
    @(
        & $d 1 K1 h1 SEND posted "Sorry for the late reply.`n---`nWe help owners like you."
        & $d 2 K2 h2 SEND drafted 'Not yet reviewed'
        & $d 3 K2 h2 SKIP posted ''
        & $d 4 K2 h2 SEND posted "One`r`n  ---  `r`n`r`n---`r`nTwo"
        & $d 5 K1 h1 SEND posted "  `n---`n "
        & $d 6 K3 h3 SEND posted 'Two chats'
        & $d 6 K3 h4 SEND posted 'Two chats'
        & $d 7 K1 h1 SEND posted 'Two keys'
        & $d 7 K2 h2 SEND posted 'Two keys'
        & $d 8 K3 h4 SEND posted 'Second number'
        & $d 9 K2 h2 SEND posted 'Old text'
        & $d 9 K2 h2 SEND posted 'New text'
        & $d 10 K2 h2 SEND unknown 'Old try'
        & $d 10 K2 h2 SEND posted 'Retry'
        & $d 11 K1 h1 SEND unknown "A
---
B"
    ) | Export-Csv "$lane/reply-drafts.csv" -Encoding utf8
    $ws
}

function New-Chat([switch]$Drop, [switch]$Reverse, [string]$Ws) {
    # Posts land in a fake chat; -Drop loses the second bubble, -Reverse stamps them newest first. Records the draft status at each post.
    $global:chat = @(); $global:posted = @()
    $post = { param($path, $body)
        $st = if ($Ws) { (Import-Csv "$Ws/lanes/a/reply-drafts.csv" | Select-Object -First 1).status }
        $global:posted += [pscustomobject]@{ path = $path; chat = $body.chatId; text = $body.text; status = $st }
        $ts = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + $(if ($Reverse) { 10 - $global:posted.Count } else { $global:posted.Count })
        if (-not ($Drop -and $global:posted.Count -eq 2)) { $global:chat += [pscustomobject]@{ fromMe = $true; body = $body.text; timestamp = $ts } }
    }.GetNewClosure()
    $read = { param($path, $query) $global:chat }
    $post, $read
}
$working = { 'WORKING' }
function Get-Draft([string]$Ws, [int]$No) { Import-Csv "$Ws/lanes/a/reply-drafts.csv" | Where-Object { [int]$_.draft_no -eq $No } }
function Send-Test([string]$Ws, [int[]]$No, $Post, $Read, $Session = $working) { & $send -Lane a -DraftNo $No -WorkspaceDir $Ws -Caller $Post -ReadCaller $Read -SessionCaller $Session -Session test -PauseSeconds 0 -LockSeconds 1 }

$ws = New-DraftLane
$post, $read = New-Chat -Ws $ws
$r = Send-Test $ws 1 $post $read
Assert-Equal 2 $global:posted.Count 'each bubble goes as its own message'
Assert-True (@($global:posted | Where-Object { $_.chat -ne '6591110001@c.us' }).Count -eq 0) 'to the prospect chat from replies.csv'
Assert-Equal 'Sorry for the late reply.' $global:posted[0].text 'the first bubble is sent exactly'
Assert-Equal 'unknown' $global:posted[0].status 'the draft is written unknown before the first bubble goes'
Assert-Equal 'sent' $r.Status 'the delivered text matches, so the draft is sent'
Assert-Equal 'sent' (Get-Draft $ws 1).status 'and reply-drafts.csv marks it sent'
Assert-Throws { Send-Test $ws 1 $post $read } 'a sent draft is refused'

$post, $read = New-Chat
Send-Test $ws 4 $post $read | Out-Null
Assert-Equal 'One|Two' (($global:posted.text) -join '|') 'CRLF text splits on padded --- lines and drops empty bubbles'
$post, $read = New-Chat
Send-Test $ws 9 $post $read | Out-Null
Assert-Equal 'New text' ($global:posted.text -join '|') 'a redrafted draft sends its last row''s text'

$ws = New-DraftLane
$post, $read = New-Chat -Drop
Send-Test $ws 1 $post $read 2>$null | Out-Null
Assert-Equal 1 $LASTEXITCODE 'an unknown draft exits 1'
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'a bubble missing from the chat leaves the draft unknown'

$ws = New-DraftLane
$post, $read = New-Chat -Reverse
Send-Test $ws 1 $post $read 2>$null | Out-Null
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'bubbles found out of order leave the draft unknown'

$ws = New-DraftLane
$post, $read = New-Chat
Assert-Throws { Send-Test $ws 1 $post $read { 'SCAN_QR_CODE' } } 'WhatsApp not WORKING is refused'
Assert-Throws { Send-Test $ws 2 $post $read } 'a draft not posted is refused'
Assert-Throws { Send-Test $ws 3 $post $read } 'a SKIP draft is refused'
Assert-Throws { Send-Test $ws 5 $post $read } 'a draft with no bubbles is refused'
Assert-Throws { Send-Test $ws 6 $post $read } 'a draft whose replies are in two chats is refused'
Assert-Throws { Send-Test $ws 7 $post $read } 'a draft covering two companies is refused'
Assert-Throws { Send-Test $ws 1, 2 $post $read } 'one bad draft in a list refuses the whole list'
Assert-Equal 0 $global:posted.Count 'and nothing went'
[pscustomobject]@{ time = 'x'; key = 'K3'; number = '+65 9111 0004'; msg_id = 's' } | Export-Csv "$ws/lanes/a/do-not-contact.csv"
Assert-Throws { Send-Test $ws 8 $post $read } 'the number of the draft reply is checked against do-not-contact.csv, any format'
Assert-Equal 'posted' (Get-Draft $ws 8).status 'a refused draft stays posted'

$lock = [IO.File]::Open("$ws/lanes/a/reply-drafts.lock", 'OpenOrCreate', 'ReadWrite', 'None')
try { Assert-Throws { Send-Test $ws 1 $post $read } 'a run is refused while another holds the lock' } finally { $lock.Dispose() }
Assert-Equal 0 $global:posted.Count 'and nothing went'

$ws = New-DraftLane
$post, $read = New-Chat
$global:LASTEXITCODE = 0
$r = Send-Test $ws 8 $post $read
Assert-Equal 0 $LASTEXITCODE 'a one-bubble draft that arrived exits 0'
Assert-Equal 'sent' (Get-Draft $ws 8).status 'and is marked sent'

# The skill's writer waits on the held lock, then appends.
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyDrafts.psm1') -Force
$laneDir = "$ws/lanes/a"
$lock = [IO.File]::Open("$laneDir/reply-drafts.lock", 'OpenOrCreate', 'ReadWrite', 'None')
try { Assert-Throws { Add-ReplyDraftRows -LaneDir $laneDir -Rows @{ key = 'K9'; draft_no = '99' } -LockSeconds 1 } 'Add-ReplyDraftRows waits on a held lock and gives up' } finally { $lock.Dispose() }
$job = Start-ThreadJob { $l = [IO.File]::Open($using:laneDir + '/reply-drafts.lock', 'OpenOrCreate', 'ReadWrite', 'None'); Start-Sleep -Milliseconds 1500; $l.Dispose() }
Start-Sleep -Milliseconds 300
$t0 = Get-Date
Add-ReplyDraftRows -LaneDir $laneDir -Rows @{ time = 't'; key = 'K9'; msg_id = 'h9'; draft_no = '99'; action = 'SEND'; status = 'posted'; text = 'x'; post_ids = 'p1' }
Assert-True (((Get-Date) - $t0).TotalMilliseconds -ge 800) 'and appends once the lock is free'
$job | Wait-Job | Remove-Job
Assert-Equal 'p1' (Get-Draft $ws 99).post_ids 'the appended row has its columns'
Assert-True (@(Import-Csv "$laneDir/reply-drafts.csv").Count -gt 10) 'and the earlier rows are kept'
# A draft whose last row is posted goes, whatever its older rows say.
$ws = New-DraftLane
$post, $read = New-Chat
$global:LASTEXITCODE = 0
Send-Test $ws 10 $post $read | Out-Null
Assert-Equal 'Retry' ($global:posted.text -join '|') 'a draft whose last row is posted is sent from that row'

# -Resolve settles an unknown draft from the chat.
function Resolve-Test([string]$Ws, [int]$No, $Read, [datetime]$Now = '2026-11-12T09:00:00', [switch]$Close) { & $send -Lane a -DraftNo $No -WorkspaceDir $Ws -ReadCaller $Read -Session test -LockSeconds 1 -Resolve -Close:$Close -Now $Now *>&1 }
$late = [DateTimeOffset]::new([datetime]'2026-11-11T09:05:00', [timespan]::FromHours(8)).ToUnixTimeSeconds()
$chatOf = { param($bodies) $msgs = @($bodies | ForEach-Object -Begin { $k = 0 } -Process { [pscustomobject]@{ fromMe = $true; body = $_; timestamp = $late + $k++ } }); { param($path, $query) $msgs }.GetNewClosure() }
$ws = New-DraftLane
Resolve-Test $ws 11 (& $chatOf @('A', 'B')) | Out-Null
Assert-Equal 'sent' (Get-Draft $ws 11 | Select-Object -Last 1).status 'Resolve: every bubble found in order marks it sent'
$ws = New-DraftLane
Resolve-Test $ws 11 (& $chatOf @()) | Out-Null
Assert-Equal 'posted' (Get-Draft $ws 11 | Select-Object -Last 1).status 'Resolve: none found 10 minutes on puts it back to posted'
$ws = New-DraftLane
$msg = Resolve-Test $ws 11 (& $chatOf @('A')) | Out-String
Assert-Equal 'unknown' (Get-Draft $ws 11 | Select-Object -Last 1).status 'Resolve: some found leaves it unknown'
Assert-True ($msg -match '\[landed\] A' -and $msg -match '\[missing\] B') 'and says which bubbles landed and which did not'
Assert-Equal 1 $LASTEXITCODE 'and exits 1'
$msg = Resolve-Test $ws 11 (& $chatOf @('A')) -Close | Out-String
Assert-Equal 'sent' (Get-Draft $ws 11 | Select-Object -Last 1).status 'Resolve -Close closes a partly delivered draft as sent'
Assert-True ($msg -match 'closed as sent by the owner') 'with a note'
$ws = New-DraftLane
$msg = Resolve-Test $ws 11 (& $chatOf @()) -Now '2026-11-11T09:05:00' | Out-String
Assert-Equal 'unknown' (Get-Draft $ws 11 | Select-Object -Last 1).status 'Resolve: none found within 10 minutes of marking stays unknown'
Assert-True ($msg -match 'too early to call: check again after 09:10') 'and says when to check again'
Assert-Equal 1 $LASTEXITCODE 'and exits 1'
$msg = Resolve-Test $ws 11 { param($path, $query) throw 'gateway down' } | Out-String
Assert-True ($msg -match 'read failure') 'Resolve: a failed read is reported as a read failure'
Assert-Equal 1 $LASTEXITCODE 'and exits 1'
Assert-Equal 'unknown' (Get-Draft $ws 11 | Select-Object -Last 1).status 'and leaves the status unchanged'
Assert-Throws { & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -ReadCaller (& $chatOf @()) -Session test -Resolve } 'Resolve refuses a draft that is not unknown'

# A failed read after the send leaves the draft unknown.
$ws = New-DraftLane
$post, $null = New-Chat
Send-Test $ws 1 $post { param($path, $query) throw 'gateway down' } 2>$null | Out-Null
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'a failed read after sending leaves the draft unknown'
# Invoke-WahaDelete calls DELETE with the chat and full serialized id escaped.
$env:WAHA_URL = 'http://invalid.test/'; $env:WAHA_SESSION = 'test'; $env:WAHA_API_KEY = 'x'
$wa = Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -PassThru -Force
& $wa { function script:Invoke-RestMethod { param($Method, $Uri) $global:del = "$Method $Uri" } }
Invoke-WahaDelete -ChatId '120363000000000001@g.us' -MessageId 'true_120363000000000001@g.us_ABC_1@lid' | Out-Null
Assert-Equal 'Delete http://invalid.test/api/test/chats/120363000000000001%40g.us/messages/true_120363000000000001%40g.us_ABC_1%40lid' $global:del 'Invoke-WahaDelete deletes by full serialized id'

# The auto-send trial: 10 sent SEND drafts in a row with unchanged text, counted after the lane's reply-trial-start.
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyDrafts.psm1') -Force
$t = Join-Path (New-TestLane) 'lanes/a'; New-Item -ItemType Directory $t -Force | Out-Null
$row = { param($no, $text, $status = 'sent', $action = 'SEND') [pscustomobject]@{ time = ''; key = 'K1'; msg_id = "m$no"; draft_no = $no; action = $action; status = $status; text = $text; post_ids = '' } }
$rows = @(foreach ($n in 1..2) { & $row $n 'before the trial' }) + @(foreach ($n in 3..11) { & $row $n 'clean' }) + @(& $row 12 'skip' 'posted' 'SKIP') + @(& $row 13 'waiting' 'posted')
Set-Content "$t/reply-trial-start" '2'
$rows | Export-Csv "$t/reply-drafts.csv" -Encoding utf8
Assert-Equal 9 (Get-CleanStreak $t) 'drafts up to reply-trial-start, SKIP and unsent drafts do not count'
Assert-True (-not (Test-AutoSendReady $t)) 'nine clean drafts: not ready'
Assert-Throws { & $send -Lane a -DraftNo 13 -WorkspaceDir (Split-Path (Split-Path $t)) -Session test -Auto } '-Auto is refused before the trial passes'
($rows + @(& $row 14 'clean')) | Export-Csv "$t/reply-drafts.csv" -Encoding utf8
Assert-True (Test-AutoSendReady $t) 'ten clean drafts in a row: ready'
$env:REPLY_DRAFT_HEADLESS = '1'
Assert-Throws { & $send -Lane a -DraftNo 13 -WorkspaceDir (Split-Path (Split-Path $t)) -Session test } 'a headless run cannot send without -Auto'
Remove-Item Env:REPLY_DRAFT_HEADLESS
($rows + @(& $row 14 'first') + @(& $row 14 'changed')) | Export-Csv "$t/reply-drafts.csv" -Encoding utf8
Assert-Equal 0 (Get-CleanStreak $t) 'a draft whose text changed resets the count'
Remove-Item "$t/reply-trial-start"
($rows | Select-Object -First 11) | Export-Csv "$t/reply-drafts.csv" -Encoding utf8
Assert-Equal 11 (Get-CleanStreak $t) 'with no reply-trial-start every draft counts'

Complete-Test
