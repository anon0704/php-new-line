# Tests for scripts/reply-desk/Send-ReplyDraft.ps1 with a mocked gateway. Invented prospects; nothing real is read or sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$send = Join-Path $PSScriptRoot '..\scripts\reply-desk\Send-ReplyDraft.ps1'

function New-DraftLane {
    $ws = New-TestLane
    $lane = Join-Path $ws 'lanes/a'; New-Item -ItemType Directory $lane -Force | Out-Null
    @(
        [pscustomobject]@{ time = '2026-11-10T10:00:00'; key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h1'; text = 'What is this about?'; class = 'context' }
        [pscustomobject]@{ time = '2026-11-10T10:00:00'; key = 'K2'; folder = 'f2'; number = '6591110002'; chat = '222@lid'; msg_id = 'h2'; text = 'Who are you?'; class = 'context' }
    ) | Export-Csv "$lane/replies.csv" -Encoding utf8
    @(
        [pscustomobject]@{ time = '2026-11-11T09:00:00'; key = 'K1'; msg_id = 'h1'; draft_no = '1'; action = 'SEND'; status = 'posted'; text = "Sorry for the late reply.`n---`nWe help owners like you." }
        [pscustomobject]@{ time = '2026-11-11T09:00:00'; key = 'K2'; msg_id = 'h2'; draft_no = '2'; action = 'SEND'; status = 'drafted'; text = 'Not yet reviewed' }
        [pscustomobject]@{ time = '2026-11-11T09:00:00'; key = 'K2'; msg_id = 'h2'; draft_no = '3'; action = 'SKIP'; status = 'posted'; text = '' }
    ) | Export-Csv "$lane/reply-drafts.csv" -Encoding utf8
    $ws
}

function New-Chat([switch]$Drop) {
    # Posts land in a fake chat; -Drop loses the second bubble.
    $global:chat = @(); $global:posted = @()
    $post = { param($path, $body)
        $global:posted += [pscustomobject]@{ path = $path; chat = $body.chatId; text = $body.text }
        if (-not ($Drop -and $global:posted.Count -eq 2)) { $global:chat += [pscustomobject]@{ fromMe = $true; body = $body.text; timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() } }
    }.GetNewClosure()
    $read = { param($path, $query) $global:chat }
    $post, $read
}
$working = { 'WORKING' }
function Get-Draft([string]$Ws, [int]$No) { Import-Csv "$Ws/lanes/a/reply-drafts.csv" | Where-Object { [int]$_.draft_no -eq $No } }

$ws = New-DraftLane
$post, $read = New-Chat
$r = & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test -PauseSeconds 0
Assert-Equal 2 $global:posted.Count 'each bubble goes as its own message'
Assert-True (@($global:posted | Where-Object { $_.chat -ne '6591110001@c.us' }).Count -eq 0) 'to the prospect chat from replies.csv'
Assert-Equal 'Sorry for the late reply.' $global:posted[0].text 'the first bubble is sent exactly'
Assert-Equal 'sent' $r.Status 'the delivered text matches, so the draft is sent'
Assert-Equal 'sent' (Get-Draft $ws 1).status 'and reply-drafts.csv marks it sent'
Assert-Throws { & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test -PauseSeconds 0 } 'a sent draft is refused'

$ws = New-DraftLane
$post, $read = New-Chat -Drop
$r = & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test -PauseSeconds 0
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'a bubble missing from the chat leaves the draft unknown'

$ws = New-DraftLane
$post, $read = New-Chat
Assert-Throws { & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller { 'SCAN_QR_CODE' } -Session test } 'WhatsApp not WORKING is refused'
Assert-Throws { & $send -Lane a -DraftNo 2 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test } 'a draft not posted is refused'
Assert-Throws { & $send -Lane a -DraftNo 3 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test } 'a SKIP draft is refused'
Assert-Throws { & $send -Lane a -DraftNo 1, 2 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test } 'one bad draft in a list refuses the whole list'
Assert-Equal 0 $global:posted.Count 'and nothing went'
[pscustomobject]@{ time = 'x'; key = 'K1'; number = '6591110001'; msg_id = 's' } | Export-Csv "$ws/lanes/a/do-not-contact.csv"
Assert-Throws { & $send -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post -ReadCaller $read -SessionCaller $working -Session test } 'a number in do-not-contact.csv is refused'
Assert-Equal 'posted' (Get-Draft $ws 1).status 'a refused draft stays posted'

Complete-Test
