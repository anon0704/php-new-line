# Tests for the reply scripts (Get-PendingReply, Send-ReplyDraft, Save-SecondOpinion) with a mocked gateway. Invented prospects; nothing real is read or sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
$desk = Join-Path $PSScriptRoot '..\scripts\reply-desk'
Import-Module (Join-Path $desk 'ReplyDrafts.psm1') -Force
Import-Module (Join-Path $desk 'SecondOpinion.psm1') -Force
Import-Module (Join-Path $desk 'Visit.psm1') -Force
$group = '120363000000000001@g.us'; $env:OWNER_MOBILE = '91110000'; $owner = '6591110000@c.us'
$today = [TimeZoneInfo]::ConvertTimeBySystemTimeZoneId([datetime]::UtcNow, 'Singapore Standard Time')
$hourAgo = $today.AddHours(-1).ToString('s'); $epochOf = { param($t) [DateTimeOffset]::new([datetime]$t, [timespan]::FromHours(8)).ToUnixTimeSeconds() }

function New-DraftLane([string[]]$Lanes = @('a')) {
    $ws = New-TestLane; New-VisitRules $ws
    foreach ($n in $Lanes) {
        $lane = Join-Path $ws "lanes/$n"; New-Item -ItemType Directory $lane -Force | Out-Null
        Set-Content "$lane/lane.md" "reply_owner: Test`nnotify_to: $group"
        'K1', 'K2' | ForEach-Object { [pscustomobject]@{ key = $_; name = "$_ Pte"; status = 'replied'; hook_arm = 'A' } } | Export-Csv "$lane/prospects.csv"
        @(
            [pscustomobject]@{ time = $hourAgo; key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h1'; text = 'What is this about?'; class = 'context' }
            [pscustomobject]@{ time = $today.AddMinutes(-30).ToString('s'); key = 'K2'; folder = 'f2'; number = '6591110002'; chat = '222@lid'; msg_id = 'h2'; text = 'Who are you?'; class = 'context' }
            [pscustomobject]@{ time = $hourAgo; key = 'K2'; folder = 'f2'; number = '6591110002'; chat = '222@lid'; msg_id = 'a1'; text = 'Thanks for contacting us'; class = 'auto' }
        ) | Export-Csv "$lane/replies.csv" -Encoding utf8
    }
    $ws
}
function New-Chat([int[]]$Drop, $Start = @()) {
    # Posts to a prospect land in a fake chat; -Drop loses those bubbles. Group posts are kept apart.
    $global:chat = @($Start); $global:posted = @(); $global:notes = @()
    $post = { param($path, $body)
        if ($body.chatId -in $group, $owner) { $global:notes += $body.text; return }
        $global:posted += [pscustomobject]@{ chat = $body.chatId; text = $body.text; status = @(Read-ReplyDrafts $global:laneDir)[-1].status }
        if ($global:posted.Count -notin $Drop) { $global:chat += [pscustomobject]@{ id = "o$($global:posted.Count)"; fromMe = $true; body = $body.text; timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() + $global:posted.Count } }
    }.GetNewClosure()
    $post, { param($path, $query) $global:chat }
}
function Send-Test([string]$Ws, [hashtable]$Arg, $Post, $Read, [string]$State = 'WORKING') { $global:laneDir = "$Ws/lanes/a"; & "$desk/Send-ReplyDraft.ps1" -Lane a -WorkspaceDir $Ws -Session test -PauseSeconds 0 -Caller $Post -ReadCaller $Read -SessionCaller { $State }.GetNewClosure() -Reader { param($p) $global:readerSaw = $p; $global:verdict } @Arg 3>$null }
$global:verdict = 'OK'
function Get-Draft([string]$Ws, [int]$No) { Import-Csv "$Ws/lanes/a/reply-drafts.csv" | Where-Object { [int]$_.draft_no -eq $No } }
$k1 = @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'SEND'; Text = 'Sorry for the late reply. ||| We help owners like you.' }
$msg = { param($id, $me, $body, $at) [pscustomobject]@{ id = $id; fromMe = $me; body = $body; timestamp = (& $epochOf $at) } }

# What to answer next
$ws = New-DraftLane; $long = @(1..200 | ForEach-Object { & $msg "m$_" ($_ % 2 -eq 0) "line $_" $today.AddDays(-2).AddMinutes($_) }); $long[0] | Add-Member hasMedia $true
$whole = (& "$desk/Get-PendingReply.ps1" -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) $long | Select-Object -Last $q.limit } | ConvertFrom-Json).conversation
Assert-True ($whole.Count -eq 200 -and $whole[0] -match 'THEM: \[picture') 'the writer is given the whole chat, with files marked'
$ws = New-DraftLane
$talk = @((& $msg 'o' $true 'our opener' $today.AddHours(-2)), (& $msg 'h1' $false 'What is this about?' $hourAgo), (& $msg 'o2' $true 'our answer' $today.AddMinutes(-5)))
$next = & "$desk/Get-PendingReply.ps1" -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) $talk } | Out-String | ConvertFrom-Json
Assert-True ($next.chat -eq '6591110001@c.us' -and $next.last_msg -eq 'h1' -and $next.lane -eq 'a' -and $next.company -eq 'K1 Pte') 'the oldest waiting chat comes first'
Assert-True ($next.conversation[0] -match 'US: our opener$' -and $next.conversation[1] -match 'THEM: What is this about\?$') 'with the conversation in order'
$next = & "$desk/Get-PendingReply.ps1" -Chat '222@lid' -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) $talk } | Out-String | ConvertFrom-Json
Assert-Equal 1 @($next.their_words).Count 'an automatic message is not among their words'
Assert-Equal 0 @(Format-Chat ($talk | Where-Object id -EQ 'none')).Count 'and nothing of ours waits when we have said nothing since'

# The last reader sees the chat and the text, and only its OK lets the text go
$post, $read = New-Chat -Start $talk
foreach ($v in 'FAULT: they never agreed to it', '', 'OK, but the tone') { $global:verdict = $v; Assert-Throws { Send-Test $ws $k1 $post $read } "the last reader stops it: '$v'" }
Assert-True (-not $global:posted -and -not (Test-Path "$ws/lanes/a/reply-drafts.csv") -and $global:readerSaw -match '(?s)US: our opener.*THEM: What is this about.*NEW\s+Sorry for the late reply\.\s+We help owners') 'nothing goes or is logged, and it read the real chat'
$global:verdict = 'OK'

# A reviewed answer goes
$post, $read = New-Chat
$r = Send-Test $ws $k1 $post $read
Assert-Equal 'Sorry for the late reply.|We help owners like you.' ($global:posted.text -join '|') 'each bubble goes as its own message'
Assert-Equal 'unknown' $global:posted[0].status 'the draft is unknown before the first bubble goes'
Assert-True ($r -match 'draft 1: sent' -and (Get-Draft $ws 1).status -eq 'sent') 'and sent once the chat shows it'
Assert-Throws { Send-Test $ws $k1 $post $read } 'the same reply is never answered twice'
Assert-Throws { Send-Test $ws @{ DraftNo = 1 } $post $read } 'nor a sent draft sent again'
Assert-Equal 2 $global:posted.Count 'and nothing more went'
$post, $read = New-Chat
Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'SKIP' } $post $read | Out-Null
Assert-True ((Get-Draft $ws 2).status -eq 'skipped' -and -not $global:posted) 'a SKIP takes the next number and sends nothing'
Assert-Equal 'NOTHING' (& "$desk/Get-PendingReply.ps1" -WorkspaceDir $ws -Session test -ReadCaller $read) 'then nothing is waiting'

# What stops a send
$ws = New-DraftLane
$post, $read = New-Chat
Assert-Throws { Send-Test $ws $k1 $post $read 'SCAN_QR_CODE' } 'WhatsApp not WORKING is refused'
foreach ($bad in 'See www.example.com', 'Call me at 9111 0001', 'Write to me@example.com', 'It is $500 a month', 'Hi [name]', '  ||| ') { Assert-Throws { Send-Test $ws ($k1 + @{} | ForEach-Object { $c = $_.Clone(); $c.Text = $bad; $c }) $post $read } "refused text: $bad" }
Assert-Throws { Send-Test $ws @{ Chat = '6591110001@c.us'; LastMsg = 'old'; Action = 'SEND'; Text = 'Hi' } $post $read } 'an answer to an older message is refused'
$post, $read = New-Chat -Start @((& $msg 'h9' $false 'One more thing' $today.AddMinutes(-1)))
Assert-Throws { Send-Test $ws $k1 $post $read } 'they wrote again: refused, so it is answered whole'
Assert-True (-not (Test-Path "$ws/lanes/a/reply-drafts.csv") -and -not $global:posted) 'none of these left a draft or a message'
$post, $read = New-Chat -Start @((& $msg 'm9' $true 'Hi, Test here' $today.AddMinutes(-1)))
Send-Test $ws $k1 $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'owner-answered' -and -not $global:posted) 'the owner already answered: nothing goes'
[pscustomobject]@{ time = 'x'; key = 'K2'; number = '+65 9111 0002'; msg_id = 's' } | Export-Csv "$ws/lanes/a/do-not-contact.csv"
Assert-Throws { Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'SEND'; Text = 'Hi' } $post $read } 'a number that asked to stop is never open'

# One bubble; they wrote again before a finish; a person here is in the conversation
$ws = New-DraftLane
$post, $read = New-Chat
Send-Test $ws @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'SEND'; Text = 'One message only.' } $post $read | Out-Null
Assert-Equal 'One message only.' ($global:posted.text -join '|') 'a one-bubble answer goes whole'
$ws = New-DraftLane
$null = Add-ReplyDraft "$ws/lanes/a" @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND ready 'Hi'
$later = & $msg 'h9' $false 'Actually, never mind' $today.AddMinutes(-2)
$post, $read = New-Chat -Start @($later)
Assert-Throws { Send-Test $ws @{ DraftNo = 1 } $post $read } 'a finish waits until their new message is recorded'
[pscustomobject]@{ time = $today.AddMinutes(-2).ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h9'; text = 'Actually, never mind'; class = 'context' } | Export-Csv "$ws/lanes/a/replies.csv" -Append
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'superseded' -and -not $global:posted -and '6591110001@c.us' -in (Get-OpenChat $ws).Chat) 'then the old draft is dropped and the new message is answered'
$global:chat = @((& $msg 'm1' $true 'Hi, Letitia here myself' $today.AddMinutes(-10)), $later)
Send-Test $ws @{ Chat = '6591110001@c.us'; LastMsg = 'h9'; Action = 'SEND'; Text = 'Sure.' } $post $read | Out-Null
Assert-True ((Get-Draft $ws 2).status -eq 'held' -and -not $global:posted -and $global:notes[0] -match 'already talking') 'an answer into a conversation a person here is having is held'
Send-Test $ws @{ DraftNo = 2 } $post $read | Out-Null
Assert-Equal 'sent' (Get-Draft $ws 2).status 'and the owner can still release it'
$ws = New-DraftLane; $post, $read = New-Chat -Start @($later)
$null = Add-ReplyDraft "$ws/lanes/a" @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND ready 'Can we come by?'
[pscustomobject]@{ time = $today.AddMinutes(-2).ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h9'; text = 'Actually, never mind'; class = 'context' } | Export-Csv "$ws/lanes/a/replies.csv" -Append
$null = Add-ReplyDraft "$ws/lanes/a" @([pscustomobject]@{ key = 'K1'; msg_id = 'h9' }) SEND held 'Noted'
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'superseded' -and -not $global:posted) 'an old answer never goes after a newer message that is held'
foreach ($bad in 'see example.com/pay', 'call 9 111 0001 2', 'only 500 dollars') { Assert-Throws { Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'SEND'; Text = $bad } $post $read } "refused: $bad" }

# HOLD and the daily limit go to the owner
$ws = New-DraftLane
$post, $read = New-Chat
Send-Test $ws ($k1 + @{ Why = 'they threaten legal action' } | ForEach-Object { $_.Action = 'HOLD'; $_ }) $post $read | Out-Null
$k1.Action = 'SEND'; $k1.Remove('Why')
Assert-True ((Get-Draft $ws 1).status -eq 'held' -and -not $global:posted -and $global:notes[0] -match 'What is this about' -and $global:notes[0] -match 'legal action') 'a HOLD sends nothing and shows the owner both sides and why'
$global:verdict = 'FAULT: no'; Assert-Throws { Send-Test $ws @{ DraftNo = 1 } $post $read } 'a held answer the owner lets go is read the same way'; $global:verdict = 'OK AGREED'
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null; $global:verdict = 'OK'
Assert-Equal 'sent yes' ((Get-Draft $ws 1).status, (Get-Draft $ws 1).agreed -join ' ') 'and goes on the owner''s word, with what the reader found'
$ws = New-DraftLane
1..5 | ForEach-Object { Add-ReplyDraft "$ws/lanes/a" @([pscustomobject]@{ key = 'K1'; msg_id = "x$_" }) SEND sent 'Hi' | Out-Null }
$post, $read = New-Chat
Send-Test $ws $k1 $post $read | Out-Null
Assert-True ((Get-Draft $ws 6).status -eq 'held' -and -not $global:posted) 'a sixth answer in a day is held: it may be two machines talking'

# A send that did not all arrive
$ws = New-DraftLane
$post, $read = New-Chat -Drop 2
Send-Test $ws $k1 $post $read | Out-Null
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'a missing bubble leaves it unknown'
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'sent' -and $global:posted.Count -eq 3 -and $global:posted[2].text -eq 'We help owners like you.') 'finishing it sends only the missing bubble'
Set-ReplyDraft "$ws/lanes/a" 1 @{ status = 'held' }; Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-Equal 3 $global:posted.Count 'nor does the owner''s word resend what already arrived'
$ws = New-DraftLane
$post, $read = New-Chat -Drop 2, 3
Send-Test $ws $k1 $post $read | Out-Null
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'held' -and $global:notes.Count -eq 1) 'a second failure is held and told, never tried for ever'
$ws = New-DraftLane
$post, $read = New-Chat -Drop 1, 2
Send-Test $ws $k1 $post $read | Out-Null
$global:chat += [pscustomobject]@{ id = 'z'; fromMe = $true; body = 'altered by the gateway'; timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'held' -and $global:posted.Count -eq 2) 'a message of ours that cannot be matched stops the resend'
$ws = New-DraftLane
$post, $null = New-Chat
$script:n = 0
Send-Test $ws $k1 $post { param($p, $q) $script:n++; if ($script:n -gt 2) { throw 'gateway down' } } | Out-Null
Assert-Equal 'unknown' (Get-Draft $ws 1).status 'a failed read after sending leaves it unknown'

# One lock for every writer, and one answer for a reply logged in two lanes
$ws = New-DraftLane 'a', 'b'
Assert-True (@(Get-OpenChat $ws).Count -eq 2 -and -not (Get-OpenChat $ws | Where-Object Lane -EQ 'b')) 'a reply logged in two lanes is open once'
$lock = [IO.File]::Open("$ws/lanes/a/reply-drafts.lock", 'OpenOrCreate', 'ReadWrite', 'None')
try { Assert-Throws { Add-ReplyDraft "$ws/lanes/a" @([pscustomobject]@{ key = 'K1'; msg_id = 'q' }) SKIP skipped -LockSeconds 1 } 'a writer waits on a held lock and gives up' } finally { $lock.Dispose() }

# Visits: only times the rules allow, written one way
$ws = New-DraftLane
$mon = [datetime]'2026-11-16 12:00'   # a Monday; 18 November is a holiday in the test rules
$rule = Get-VisitRule $ws
$fault = { param($t, $v = @(), $k = 'K1') Get-VisitFault $rule $v $k ([datetime]$t) $mon }
foreach ($bad in '2026-11-21 10:00', '2026-11-18 10:00', '2026-11-24 18:00', '2026-11-24 08:30', '2026-11-19 10:00', '2026-11-16 15:00', '2031-11-24 10:00') { Assert-True ([bool](& $fault $bad)) "no visit at $bad" }
Assert-True (-not (& $fault '2026-11-20 10:00') -and -not (& $fault '2026-11-24 17:30')) 'two full working days later, and the last start of the day, are fine'
$other = [pscustomobject]@{ Key = 'K2'; Company = 'K2 Pte'; Agreed = $true; Times = @([datetime]'2026-11-24 10:00'); Offered = @([datetime]'2026-11-24 10:00') }
Assert-True ((& $fault '2026-11-24 11:30' @($other)) -and -not (& $fault '2026-11-24 12:00' @($other)) -and -not (& $fault '2026-11-24 11:30' @($other) 'K2')) 'two hours between two companies'
$mine = [pscustomobject]@{ Key = 'K1'; Company = 'K1 Pte'; Agreed = $false; Times = @([datetime]'2026-11-17 10:00'); Offered = @([datetime]'2026-11-17 10:00') }
Assert-True (-not (& $fault '2026-11-17 10:00' @($mine))) 'a time we offered still stands the day before'
Assert-Equal '2026-11-24 10:00' (ConvertFrom-VisitText 'See you on Tuesday 24 November at 10:00am.' $mon)[0].ToString('yyyy-MM-dd HH:mm') 'a visit is read from the text'
Assert-Equal 2027 (ConvertFrom-VisitText 'Friday 8 January at 10:00am' $mon)[0].Year 'January is next year'
foreach ($bad in 'Wednesday 24 November at 10:00am', 'see you Tuesday', 'tomorrow works', 'at 3pm', 'on 24 Nov', 'Tuesday 24 November at 10am', 'Saturday 2 January at 10:00AM', 'Tues at noon', "3 o'clock") { Assert-Throws { ConvertFrom-VisitText $bad $mon } "refused: $bad" }

$slots = @(Get-VisitSlots $ws 'K1' $today)
$post, $read = New-Chat
$visit = { param($text, $more = @{}) $a = @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'SEND'; Text = $text } + $more; Send-Test $ws $a $post $read }
Assert-Throws { & $visit 'See you on Saturday 2 January at 10:00am' @{ About = 'x' } } 'a visit outside the rules never goes'
Assert-Throws { & $visit "See you on $($slots[0])" } 'an agreed visit needs a line on what they do'
& $visit "We could come on $($slots[0]) or $($slots[3])." | Out-Null
Assert-True ((Get-Draft $ws 1).visit -match '^\S+ 10:00;\S+ 15:00$' -and (Get-Visits $ws).Agreed -eq $false) 'two times are an offer'
Assert-Equal $slots[0] @((& "$desk/Get-PendingReply.ps1" -WorkspaceDir $ws -Session test -ReadCaller $read | ConvertFrom-Json).visit_slots)[0] 'the writer is given the times that are free'

# The owner's word on a held answer, and what it teaches
Import-Module (Join-Path $desk 'OwnerWord.psm1') -Force
$ws = New-DraftLane; $laneA = "$ws/lanes/a"; $later = $today.AddMinutes(10)
$post, $read = New-Chat
$global:finished = @(); $global:said = @(); $global:mailed = @(); $env:SENDER_EMAIL = 'desk@example.com'; $env:SENDER_NAME = 'Desk'
$word = { param([string[]]$texts) $global:said = @(foreach ($t in $texts) { [pscustomobject]@{ id = "w$([guid]::NewGuid())"; fromMe = $false; body = $t; timestamp = (& $epochOf $script:later) }; $script:later = $script:later.AddSeconds(5) })
    $global:notes = @(); Receive-OwnerWord $ws { param($p, $q) if ($p -match '/lids$') { return } $global:said } $post { param($l, $n) $global:finished += "$l $n"; "draft ${n}: sent" } 'test' $script:later.AddMinutes(2) { param($m) $global:mailed += $m } { param($p) $global:asked += $p; $global:understood } }
$hold = @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'HOLD'; Text = 'Yes, we do.'; Why = 'not in the list'; Learn = 'Audit: yes, we do audits' }
Send-Test $ws $hold $post $read | Out-Null
Assert-True ($global:notes[0] -match 'Needs you: A1' -and $global:notes[0] -match 'answer this myself next time' -and -not (Get-OpenChat $ws | Where-Object Key -EQ 'K1')) 'a held answer waits for the owner, with what it would teach'
& $word 'ok'
Assert-True ($global:notes[0] -match 'say \*A1 send' -and -not $global:finished -and (Get-Draft $ws 1).status -eq 'held') 'a bare ok sends nothing'
& $word 'A7 send'
Assert-True ($global:notes[0] -match 'A7 is not waiting') 'an unknown number is said so'
& $word 'A1 send'
Assert-Equal 'a 1' ($global:finished -join ',') 'send releases it'
& $word 'Tell them we do,', 'but only for small firms'
Assert-True ((Get-Draft $ws 1).status -eq 'taught' -and (Get-OpenChat $ws | Where-Object Key -EQ 'K1').OwnerSaid -eq "Tell them we do,`nbut only for small firms") 'their own words, in one or more messages, open the chat again'
$taught = @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'SEND'; Text = 'We do, for small firms.'; OwnerSaid = $true; Learn = 'Audit: yes, for small firms only' }
Assert-Throws { Send-Test $ws ($taught + @{} | ForEach-Object { $c = $_.Clone(); $c.Text = 'It is $500.'; $c }) $post $read } 'a price the owner did not write is still refused'
Assert-Throws { Send-Test $ws ($taught + @{} | ForEach-Object { $c = $_.Clone(); $c.Remove('OwnerSaid'); $c }) $post $read } 'a text written before the owner spoke is refused'
Send-Test $ws $taught $post $read | Out-Null
Assert-True ((Get-Draft $ws 2).status -eq 'sent' -and (Get-Draft $ws 2).owner_said) 'and the new answer goes'
Assert-Throws { Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'SEND'; Text = 'Hi'; Learn = 'Audit: yes, all of them' } $post $read } 'the desk cannot teach itself'
$global:hosted = @(); $hostOk = { param($to, $text, $from) $global:hosted += "$to|$from|$text" }
$global:notes = @(); 1..2 | ForEach-Object { Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today }
$rules = Get-Content "$ws/rules/messaging.md" -Raw
Assert-True ($rules -match '(?s)no figure\.\s+- \*\*Audit:\*\* yes, for small firms only \(owner, [^)]+\)\s+## Next section\s+Text\.' -and $global:notes.Count -eq 1 -and $global:notes[0] -match 'Added to the reply rules') 'the answer joins the list once, and the owner is told'

# An agreed visit: the person who attends is asked once, from the lane's account, and the owner gets a copy
$ws = New-DraftLane; $laneA = "$ws/lanes/a"
Add-Content "$laneA/lane.md" "visit_to: 91110009 Sam`nvisit_from: own phone`n- Lead source: test list"
$post, $read = New-Chat
$global:verdict = 'OK AGREED'; & $visit "Noted, $($slots[0])." @{ About = 'runs two test kitchens' } | Out-Null; $global:verdict = 'OK'
$global:hosted = @(); $global:notes = @()
1..2 | ForEach-Object { Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today }
Assert-True ($global:hosted.Count -eq 1 -and $global:hosted[0] -match '(?s)^6591110009@c\.us\|own phone\|.*Hi Sam, are you free on \*' -and $global:hosted[0].Contains($slots[0]) -and $global:hosted[0] -match '(?s)K1 Pte.*test list.*two test kitchens') 'one message with the time, company, lane and what they do'
Assert-True ($global:notes.Count -eq 1 -and $global:notes[0] -match 'Sent to Sam from your number' -and $global:notes[0] -match 'A1 not free') 'and a copy to the owner'
Set-ReplyDraft $laneA 1 @{ told = '' }; $global:notes = @()
1..5 | ForEach-Object { Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post { $global:hosted += 'try'; throw 'down' } $today 3>$null }
Assert-True (@($global:hosted -eq 'try').Count -eq 3 -and (Get-Draft $ws 1).told -eq 'yes' -and $global:notes.Count -eq 1 -and $global:notes[0] -match 'could not message') 'three tries, then the owner is asked to forward it'
& $word 'A1 Sam is free'
Send-Test $ws @{ Chat = '6591110001@c.us'; LastMsg = 'h1'; Action = 'SKIP'; OwnerSaid = $true } $post $read | Out-Null
Assert-True ((Get-Draft $ws 1).status -eq 'sent' -and -not (Get-Draft $ws 2) -and (Get-Visits $ws).Agreed) 'a comment that changes nothing leaves the visit standing, and the next word can still change it'
& $word 'A1 not free, offer two other times'
Assert-Equal 'taught' (Get-Draft $ws 1).status 'the owner can change a visit that was agreed'

Assert-True (Get-Visits $ws).Agreed 'a visit the owner is changing still holds its time until the change goes'
Set-ReplyDraft $laneA 1 @{ time = $today.AddMinutes(-1).ToString('s') }   # the fake owner writes in the future
[pscustomobject]@{ time = $today.AddMinutes(-3).ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h9'; text = 'ok thanks'; class = 'context' } | Export-Csv "$laneA/replies.csv" -Append
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h9' }) SKIP skipped
$global:chat += & $msg 'h9' $false 'ok thanks' $today.AddMinutes(-3)
& $visit "Sorry, could we do $($slots[2]) or $($slots[5])?" @{ About = 'runs two test kitchens'; OwnerSaid = $true } | Out-Null
Assert-True ((Get-Draft $ws 3).status -eq 'sent' -and -not (Get-Visits $ws).Agreed) 'and the change goes though they wrote a closing word since'

$ws = New-DraftLane; $laneA = "$ws/lanes/a"
foreach ($n in 1..10) { $null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND sent 'Hi' -More @{ visit = $(if ($n -eq 10) { '2027-01-06 15:00' } else { '2027-01-05 10:00;2027-01-06 15:00' }); told = 'yes' } }
Set-ReplyDraft $laneA 9 @{ time = $today.AddHours(1).ToString('s') }
Assert-Equal '2027-01-06 15:00' (Get-Visits $ws).Times[0].ToString('yyyy-MM-dd HH:mm') 'a later word on an earlier offer leaves the latest visit standing'

# An answer that names its draft in plain words, by date, company or number, and the calendar
$ws = New-DraftLane; $laneA = "$ws/lanes/a"; $post, $read = New-Chat
Add-Content "$laneA/lane.md" "visit_to: 91110009 Sam`nvisit_calendar: boss@example.com"
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND sent 'Hi' -More @{ visit = '2027-12-29 10:00'; told = 'yes'; agreed = 'yes' }
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K2'; msg_id = 'h2' }) SEND sent 'Hi' -More @{ visit = '2028-01-07 10:00;2028-01-14 15:00'; told = 'yes' }
& $word '29 Dec ok'
Assert-True ($global:notes.Count -eq 1 -and $global:notes[0] -match 'A1\*.*29 December at 10:00am stands.*boss@example' -and (Get-Draft $ws 1).status -eq 'sent') 'a date and ok confirms that visit, with nothing sent to them'
$ics = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(([regex]::Match($global:mailed[0].Mime, '(?s)text/calendar; charset=utf-8; method=REQUEST\r\n[^\r]+\r\n\r\n(.+?)\r\n--').Groups[1].Value -replace '\s'))) -replace "`r`n "
Assert-True ($global:mailed.Count -eq 1 -and $global:mailed[0].To -eq 'boss@example.com' -and $ics -match 'DTSTART:20271229T020000Z\r\nDTEND:20271229T023000Z\r\nSUMMARY:Visit: K1 Pte\\, with Sam') 'and it goes in the calendar at Singapore time'
& $word 'A2 ok'
Assert-True ($global:mailed.Count -eq 1 -and $global:notes[0] -match 'reply with its date') 'a time they have not picked does not'
Set-ReplyDraft $laneA 1 @{ visit = '2027-12-30 10:00' }; & $word 'K1 ok'
$uid = { param($m) [regex]::Match($m.Invite, 'UID:\S+').Value }
Assert-True ($global:mailed.Count -eq 2 -and (& $uid $global:mailed[0]) -eq (& $uid $global:mailed[1])) 'a new time moves the same calendar entry'
Set-ReplyDraft $laneA 1 @{ visit = '2027-12-29 10:00' }
& $word '29 December ok', '7 Jan not free, offer another time'
Assert-True ((Get-Draft $ws 1).status -eq 'sent' -and (Get-Draft $ws 2).owner_said -eq '7 Jan not free, offer another time') 'each message goes to the visit it names'
& $word 'not free that day'
Assert-True ($global:notes[0] -match 'Which one' -or (Get-Draft $ws 1).status -eq 'sent') 'words that name none are asked about'
$ws = New-DraftLane; $laneA = "$ws/lanes/a"
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND held 'Hi'
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K2'; msg_id = 'h2' }) SEND sent 'Hi' -More @{ visit = '2027-12-29 10:00'; told = 'yes' }
& $word 'A1 tell them yes', '29 Dec is also fine for them'
Assert-True ((Get-Draft $ws 1).owner_said -match 'also fine' -and (Get-Draft $ws 2).status -eq 'sent') 'once a number is given, later words stay with it'

$ws = New-DraftLane; $laneA = "$ws/lanes/a"
Add-Content "$laneA/lane.md" "visit_to: 91110009 Sam`nvisit_calendar: boss@example.com"
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND sent 'Hi' -More @{ visit = '2027-12-29 10:00'; told = 'yes' }
$global:mailed = @(); & $word 'ok'
Assert-True ($global:mailed.Count -eq 1) 'a bare ok with one visit open is for that visit'
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K2'; msg_id = 'h2' }) SEND sent 'Hi' -More @{ visit = '2028-01-07 10:00'; told = 'yes' }
$global:mailed = @(); & $word 'A1 ok', 'K2 ok'
Assert-True ($global:mailed.Count -eq 2 -and (Get-Draft $ws 1).status -eq 'sent') 'a second visit named after a numbered one gets its own ok'
foreach ($t in "K1 ok`nK2 ok", "29 Dec ok`n7 Jan ok", "A1 ok`nK2 ok") { $global:mailed = @(); & $word $t; Assert-True ($global:mailed.Count -eq 2 -and (Get-Draft $ws 1).status -eq 'sent') "two visits in one message: $($t -replace '\n', ' / ')" }
$global:mailed = @(); & $word "K1 ok`nbut bring the sample"
Assert-True ($global:mailed.Count -eq 0 -and $global:notes[0] -match 'Nothing went in your calendar') 'an ok with more words says the calendar was left alone'
$null = Set-ReplyDraft $laneA 1 @{ status = 'sent' }
& $word 'decide 29 things'
Assert-True ($global:notes[0] -match 'Which one') 'a word that only starts like a month is no date'

# The owner decides a time: it goes in the calendar and nobody is asked, but it is agreed only when the prospect says so
$ws = New-DraftLane; $laneA = "$ws/lanes/a"; $post, $read = New-Chat
Add-Content "$laneA/lane.md" "visit_to: 91110009 Sam`nvisit_calendar: boss@example.com"
& $visit "Could we do $($slots[2]) or $($slots[5])?" @{ About = 'runs two test kitchens' } | Out-Null
Set-ReplyDraft $laneA 1 @{ told = 'yes' }
$two = [datetime]((Get-Draft $ws 1).visit -split ';')[0]
& $word "$($two.ToString('d MMMM')) okay"
Assert-Equal 'taught' (Get-Draft $ws 1).status 'an ok to one of two times is their decision'
$p = & "$desk/Get-PendingReply.ps1" -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) (& $msg 'h1' $false 'What is this about?' $hourAgo), (& $msg 'o2' $true 'one of two times?' $today.AddMinutes(-5)) } | Out-String | ConvertFrom-Json
Assert-True (@($p.their_words).Count -eq 0 -and $p.no_answer_yet -match 'US: one of two times' -and -not $p.visit_agreed) 'the writer is told they have said nothing since our last message'
$go = @{ About = 'runs two test kitchens'; OwnerSaid = $true }
& $visit "Would $($slots[2]) work for you?" $go | Out-Null
$global:hosted = @(); $global:notes = @(); $global:mailed = @()
1..2 | ForEach-Object { Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today { param($m) $global:mailed += $m } }
Assert-True (-not $global:hosted -and $global:mailed.Count -eq 1 -and $global:notes.Count -eq 1 -and $global:notes[0] -match 'I asked them for.*as you said\. They have not answered yet.*boss@example.*did not message Sam') 'the time they chose is in the calendar once, and nobody is asked'
$sent = Get-AnsweredDraft $ws | Where-Object DraftNo -EQ 2
Assert-True (-not (Get-Visits $ws).Agreed -and $global:mailed[0].Invite -match 'SUMMARY:Waiting for their yes' -and $global:mailed[0].Invite -match 'TENTATIVE') 'it is not agreed until the prospect says yes'
Assert-True ((Format-Exchange $sent) -notmatch 'They wrote|What is this about' -and (Format-Exchange $sent) -match '(?s)The owner asked for this one.*We replied') 'and the notice does not pass it off as an answer'
Assert-True ([bool](Get-VisitFault (Get-VisitRule $ws) (Get-Visits $ws) 'K2' $two $today)) 'yet nobody else is offered that time'
foreach ($n in 1, 2) { [pscustomobject]@{ time = $today.AddMinutes(-5 + $n).ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = "y$n"; text = "yes part $n"; class = 'context' } | Export-Csv "$laneA/replies.csv" -Append }
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'y1' }) SKIP skipped
$yes = @{ Chat = '6591110001@c.us'; LastMsg = 'y2'; Action = 'SEND'; Text = "Great, $($slots[2]) it is. ||| Which address should I come to?" }
$rows = Get-Content "$laneA/reply-drafts.csv" -Raw; $ours = @($global:chat)
$global:chat = @(); Send-Test $ws ($yes + @{ About = 'runs two test kitchens' }) $post $read | Out-Null
$global:hosted = @(); $global:notes = @(); Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today { param($m) $global:mailed += $m }
Assert-True (-not (Get-Visits $ws).Agreed -and -not $global:hosted -and -not $global:notes -and $global:mailed.Count -eq 1) 'a time we state is not agreed unless the last reader saw them accept it, and passes nothing on'
Assert-Equal (Get-Draft $ws 2).owner_said (Get-Draft $ws 4).owner_said 'and the owner''s choice is kept for when they accept'
Set-Content "$laneA/reply-drafts.csv" $rows -Encoding utf8; $global:chat = $ours
$global:chat = @((& $msg 'y1' $false 'yes part 1' $today.AddMinutes(-4)), (& $msg 'y2' $false 'yes part 2' $today.AddMinutes(-3)))
Assert-Throws { Send-Test $ws $yes $post $read } 'a visit agreed at last needs the line on what they do'
$global:verdict = 'OK AGREED'; Send-Test $ws ($yes + @{ About = 'runs two test kitchens' }) $post $read | Out-Null; $global:verdict = 'OK'
$global:notes = @(); Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today { param($m) $global:mailed += $m }
Assert-True ((Get-Visits $ws).Agreed -and -not $global:hosted -and $global:mailed.Count -eq 2 -and $global:mailed[1].Invite -match 'SUMMARY:Visit' -and $global:notes[0] -match 'is agreed with them') 'their yes makes it agreed, updates the calendar, and still asks nobody'
Assert-True ((Format-Exchange (Get-AnsweredDraft $ws | Where-Object DraftNo -EQ 4)) -match '(?s)They wrote.*yes part 1.*yes part 2.*We replied.*Great') 'the notice shows every part of what they wrote, with the answer to it'
$null = Set-ReplyDraft $laneA 4 @{ status = 'skipped'; visit = '' }
Set-ReplyDraft $laneA 2 @{ status = 'taught'; owner_said = "Check if $($two.ToString('d MMMM')) is ok"; time = $today.AddMinutes(-1).ToString('s') }
& $visit "Could we do $($slots[2])?" $go | Out-Null
Assert-True (-not (Get-Draft $ws 5).told) 'a question about a date is no decision'
Set-ReplyDraft $laneA 5 @{ told = 'chosen' }; $global:notes = @()
1..2 | ForEach-Object { Complete-OwnerWork @(Get-AnsweredDraft $ws) $ws $post $hostOk $today { throw 'mail down' } }
Assert-True ($global:notes.Count -eq 1 -and $global:notes[0] -match 'A5 ok\* to try again') 'a calendar that fails is told once'

# The notice shows exactly what our answer answers
$table = [ordered]@{
    'their new words only, once the old ones were answered' = @(@('h1', 'SEND', 'sent'), @('h1;y1', 'SEND', 'sent')), 'y1'
    'words held and never answered too' = @(@('h1', 'SEND', 'superseded'), @('y1', 'SEND', 'sent')), 'h1;y1'
    'not what a person here answered' = @(@('h1', 'SKIP', 'skipped'), @('y1', 'SEND', 'owner-answered'), @('y2', 'SEND', 'sent')), 'y2'
    'not what another contact there wrote' = @(@('z1', 'SKIP', 'skipped'), @('y1', 'SEND', 'sent')), 'y1'
}
foreach ($case in $table.Keys) {
    $ws = New-DraftLane; $laneA = "$ws/lanes/a"; $rows, $want = $table[$case]
    foreach ($id in 'y1', 'y2', 'z1') { [pscustomobject]@{ time = $today.ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = $(if ($id -eq 'z1') { '333@lid' } else { '6591110001@c.us' }); msg_id = $id; text = $id; class = 'context' } | Export-Csv "$laneA/replies.csv" -Append }
    foreach ($r in $rows) { $null = Add-ReplyDraft $laneA @($r[0] -split ';' | ForEach-Object { [pscustomobject]@{ key = 'K1'; msg_id = $_ } }) $r[1] $r[2] 'Hi' }
    Assert-Equal $want (@(Get-AnsweredDraft $ws)[-1].Burst.msg_id -join ';') "the notice shows $case"
}

# Words that name no visit plainly are read in the light of the chat
$ws = New-DraftLane; $laneA = "$ws/lanes/a"
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND sent 'Hi' -More @{ visit = '2027-12-29 10:00'; told = 'yes' }
$null = Add-ReplyDraft $laneA @([pscustomobject]@{ key = 'K2'; msg_id = 'h2' }) SEND sent 'Hi' -More @{ visit = '2028-01-07 10:00'; told = 'yes' }
$global:understood = 'NONE'; & $word 'I am away then'
Assert-True ($global:notes[0] -match 'Which one' -and (Get-Draft $ws 1).status -eq 'sent') 'what the chat does not settle is asked'
$global:asked = @(); $global:understood = 'A1'; & $word 'send'
Assert-True (-not $global:asked -and $global:notes[0] -match 'Which one') 'a bare send is never guessed'
& $word 'I am overseas 27 to 29', 'Can change date'
Assert-True ($global:asked.Count -eq 1 -and $global:asked[0] -match 'A1: K1.*29 December' -and (Get-Draft $ws 1).owner_said -eq "I am overseas 27 to 29`nCan change date" -and (Get-Draft $ws 2).status -eq 'sent') 'what it settles is not'
$global:understood = $null

# Several words at once, a failed notice, and labels that clash
$ws = New-DraftLane; $laneA = "$ws/lanes/a"
$post, $read = New-Chat
$holdBoth = { Send-Test $ws $hold $post $read | Out-Null; Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'HOLD'; Text = 'We are PHP.' } $post $read | Out-Null }
& $holdBoth; $global:finished = @()
& $word "A1 yes please send it`nA2 skip", 'thanks'
Assert-True (($global:finished -join ',') -eq 'a 1' -and (Get-Draft $ws 2).status -eq 'skipped') 'two drafts in one message, and a thank you after'
$global:finished = @()
& $word "A1 send`nA2 the fee is `$500`nfor the year"
Assert-True (($global:finished -join ',') -eq 'a 1' -and (Get-Draft $ws 1).status -eq 'held' -and $global:notes[0] -match 'A2 is not waiting') 'words for a draft that is closed never go to the other one'
& $word 'A2 tell them we do,', 'but the fee is $500'
Assert-Equal 'held' (Get-Draft $ws 1).status 'nor do the lines that follow them'
$ws = New-DraftLane; & $holdBoth; $goodPost = $post; $post = { throw 'gateway down' }
& $word 'A1 skip', 'A2 the fee is $500' 3>$null
Assert-True ((Get-Draft $ws 1).status -eq 'skipped' -and (Get-Draft $ws 2).status -eq 'taught') 'a notice that fails loses none of the owner''s words'
$post = $goodPost
Assert-Throws { Send-Test $ws @{ Chat = '222@lid'; LastMsg = 'h2'; Action = 'SEND'; Text = 'It is $50 a month.'; OwnerSaid = $true } $post $read } 'a price other than the owner''s is refused'
$ws = New-DraftLane; & $holdBoth; & $word 'yes send'
Assert-True ($global:notes[0] -match 'Which one.*A1.*A2' -and (Get-Draft $ws 1).status -eq 'held') 'an unlabelled word with two waiting is asked about'
$ws = New-DraftLane 'a', 'ab'; $global:finished = @()
foreach ($l in 'a', 'ab') { $null = Add-ReplyDraft "$ws/lanes/$l" @([pscustomobject]@{ key = 'K1'; msg_id = 'h1' }) SEND held 'Hi' }
& $word 'A1 send'
Assert-True (-not $global:finished -and $global:notes[0] -match 'Two lanes') 'a number two lanes share releases neither'

# A later closing word is skipped; the held question still waits and can still go
$ws = New-DraftLane; $laneA = "$ws/lanes/a"; $post, $read = New-Chat
Send-Test $ws $hold $post $read | Out-Null
[pscustomobject]@{ time = $today.AddMinutes(-3).ToString('s'); key = 'K1'; folder = 'f1'; number = '6591110001'; chat = '6591110001@c.us'; msg_id = 'h9'; text = 'ok thanks'; class = 'context' } | Export-Csv "$laneA/replies.csv" -Append
$global:chat += & $msg 'h9' $false 'ok thanks' $today.AddMinutes(-3)
Send-Test $ws @{ Chat = '6591110001@c.us'; LastMsg = 'h9'; Action = 'SKIP' } $post $read | Out-Null
Send-Test $ws @{ DraftNo = 1 } $post $read | Out-Null
Assert-Equal 'sent' (Get-Draft $ws 1).status 'a held answer goes though a closing word was skipped'

# The blind second opinion
$ws = New-DraftLane
$post, $read = New-Chat
Send-Test $ws $k1 $post $read | Out-Null
$talk = @((& $msg 'h1' $false 'What is this about?' $hourAgo), (& $msg 'o2' $true 'our secret answer' $today.AddMinutes(-5)))
$o = & "$desk/Get-PendingReply.ps1" -Opinion -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) $talk } | Out-String
Assert-True ($o -match 'What is this about' -and $o -notmatch 'secret|late reply') 'the second reader never sees what was sent'
$save = { param($a) & "$desk/Save-SecondOpinion.ps1" -Lane a -DraftNo 1 -WorkspaceDir $ws -Caller $post @a }
Assert-Throws { & $save @{ Verdict = 'same' } } 'no verdict before an own answer'
Assert-True ((& $save @{ Action = 'SEND'; Text = 'Mine ||| Two' }) -match 'Sorry for the late reply' ) 'saving it shows what went'
$global:notes = @()
& $save @{ Verdict = 'material'; Why = 'their question is not answered' } | Out-Null
Assert-True ($global:notes.Count -eq 1 -and $global:notes[0] -match 'You might want to change this reply' -and $global:notes[0] -match 'Sorry for the late reply' -and $global:notes[0] -match 'Mine' -and $global:notes[0] -match 'not answered') 'a material difference shows the owner both versions and why'
& $save @{ Verdict = 'material'; Why = 'again' } | Out-Null
Assert-True ($global:notes.Count -eq 1 -and -not (Get-OpinionDue $ws)) 'once only'

$ws = New-DraftLane; $post, $read = New-Chat
Send-Test $ws $k1 $post $read | Out-Null
$talk = @((& $msg 'h1' $false 'What is this about?' $hourAgo), (& $msg 'o2' $true 'a word in between' $today.AddMinutes(-9)), (& $msg 'o3' $true 'Sorry for the late reply.' $today.AddMinutes(-5)))
$o = & "$desk/Get-PendingReply.ps1" -Opinion -WorkspaceDir $ws -Session test -ReadCaller { param($p, $q) $talk } | Out-String
Assert-True ($o -match 'a word in between' -and $o -notmatch 'late reply') 'but sees all that came before it'

# Invoke-WahaDelete calls DELETE with the chat and full serialized id escaped.
$env:WAHA_URL = 'http://invalid.test/'; $env:WAHA_SESSION = 'test'; $env:WAHA_API_KEY = 'x'
$wa = Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -PassThru -Force
& $wa { function script:Invoke-RestMethod { param($Method, $Uri) $global:del = "$Method $Uri" } }
Invoke-WahaDelete -ChatId '120363000000000001@g.us' -MessageId 'true_120363000000000001@g.us_ABC_1@lid' | Out-Null
Assert-Equal 'Delete http://invalid.test/api/test/chats/120363000000000001%40g.us/messages/true_120363000000000001%40g.us_ABC_1%40lid' $global:del 'Invoke-WahaDelete deletes by full serialized id'

Complete-Test
