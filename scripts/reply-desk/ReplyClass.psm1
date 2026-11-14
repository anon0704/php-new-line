# Classifies a WhatsApp reply by its text: auto, stop, source, context, refusal or interest.
# Ordered rules; a reply no rule claims is 'interest', so an ambiguous reply is treated as human and no lead is lost.

$script:Stop = '(?i)\b(remove (me|us)|unsubscribe|stop (messag|contact|send|text|whatsapp)\w*|do not (contact|message|text|whatsapp)|don''?t (contact|message|text|whatsapp)|take (me|us) off|no more messages|opt[- ]?out)\b'
$script:Source = '(?i)\b(how|where)\b.{0,25}\b(get|got|obtain\w*|find|found)\b.{0,25}\b(my|our|this|the)\b.{0,15}\b(no|number|mobile|contact|phone|details)\b|\bwho gave you\b'
$script:Refusal = '(?i)\b(no thanks|no thank you|not interested|not required|no need|don''?t need|we(''re| are) (good|fine|ok|okay|covered)|already (have|set|using|got)|have (our|an?|someone)\b.{0,20}(accountant|accounts?|team|someone|in-?house)|new team member)\b'
$script:Strong = '(?i)(auto[- ]?reply|automated|out of (the )?office|office hours|operating hours|business hours|working hours|unavailable|\bpress \d|reply with \d|^/start\b|chat\b.{0,15}\bclosed|inactivity|customer service representative|welcome to)'
$script:Weak = '(?i)(thank you for (contacting|reaching|your message|messaging)|thanks for (contacting|reaching|your message|messaging)|how (may|can) we help|will (get back|respond|reply)|let us know|please provide|kindly send)'
$script:FirstPerson = '(?i)\b(i''ll|i will|i am|i''m|my boss|my team)\b'
$script:Greeting = '(?i)^(hi|hello|hey|hi there|hello there|good (morning|afternoon|evening))[\s!.,?]*$'
$script:Context = '(?i)\b(what (is|''s) (this|it)( about)?|who (is this|are you|is it)|what do you (want|offer)|what company|may i know (who|what))\b'
$script:Priority = 'auto', 'context', 'source', 'refusal', 'interest', 'stop'   # lowest to highest

function Get-ReplyClass {
    param([AllowEmptyString()][string]$Text)
    $t = ($Text -replace '[‘’]', "'" -replace '\s+', ' ').Trim()
    if (-not $t) { return 'interest' }
    if ($t -match $script:Stop) { return 'stop' }
    if ($t -match $script:Source) { return 'source' }
    if ($t -match $script:Refusal) { return 'refusal' }
    if ($t -match $script:Strong) { return 'auto' }
    if ($t -match $script:Weak -and $t -notmatch $script:FirstPerson) { return 'auto' }
    if ($t -match $script:Greeting -or ($t.Length -le 60 -and $t -match $script:Context)) { return 'context' }
    'interest'
}

function Get-TopReplyClass {
    # The highest class among a prospect's replies; 'auto' when it has none.
    param([AllowEmptyCollection()][string[]]$Classes = @())
    $top = 'auto'
    foreach ($c in $Classes) { if ([array]::IndexOf($script:Priority, $c) -gt [array]::IndexOf($script:Priority, $top)) { $top = $c } }
    $top
}

function Test-HumanReplyClass([string]$Class) { $Class -and $Class -ne 'auto' }

Export-ModuleMember -Function Get-ReplyClass, Get-TopReplyClass, Test-HumanReplyClass
