# Tests for scripts/reply-desk/ReplyDraft.psm1 on a temporary workspace. Invented companies; nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\reply-desk\ReplyDraft.psm1') -Force

$ws = New-TestLane
$lane = Join-Path $ws 'lanes/a'; New-Item -ItemType Directory $lane -Force | Out-Null
@'
# a
reply_owner: Letitia
chase_source: Your number is listed in the public contractor registry.
chase_lines:
- Keying and matching: We set up AI that reads supplier invoices and matches them to your POs.
- Cash across projects: We build a rolling cash forecast from the claims due in and payments due out.
- Profit per project: We tag costs to each project so budget against actual shows monthly.
- Seeing what's owed: We bill progress claims monthly and keep a debtor ageing per project.

| Row | WhatsApp | Call | Email | LinkedIn |
|---|---|---|---|---|
| 1 | Keying and matching | Cash across projects | Profit per project | Seeing what's owed |
| 2 | Cash across projects | Profit per project | Seeing what's owed | Keying and matching |
'@ | Set-Content "$lane/lane.md" -Encoding utf8
@([pscustomobject]@{ time = '2026-11-02T10:00:00'; key = 'K1'; row = '1' }) | Export-Csv "$lane/rotation-log.csv" -NoTypeInformation
$cols = 'time', 'key', 'folder', 'account', 'recipient', 'file', 'hash', 'result', 'error'
function Add-SendFixture([string]$Channel, [string]$Key) {
    $o = [ordered]@{}; foreach ($c in $cols) { $o[$c] = '' }; $o.time = '2026-11-02T10:00:00'; $o.key = $Key; $o.result = 'sent'
    [pscustomobject]$o | Export-Csv "$lane/sends-$Channel.csv" -Append -NoTypeInformation
}
Add-SendFixture whatsapp 'K1'; Add-SendFixture email 'K1'
$env:CHASE_SLOT_HOURS = '11:00,15:30'
$tue = [datetime]'2026-11-17T09:00:00'   # a Tuesday

$s = Get-ChaseSlots -Now $tue
Assert-Equal 'Wed 18 Nov, 11am' $s[0] 'slot 1 is the next weekday at the first hour'
Assert-Equal 'Thurs 19 Nov, 3:30pm' $s[1] 'slot 2 is the weekday after at the second hour'
$fri = Get-ChaseSlots -Now ([datetime]'2026-11-20T09:00:00')
Assert-Equal 'Mon 23 Nov, 11am' $fri[0] 'slots skip the weekend'
Assert-Equal 'Tues 24 Nov, 3:30pm' $fri[1] 'the second slot is the next weekday'
$env:CHASE_SLOT_HOURS = '10:00'
$one = Get-ChaseSlots -Now $tue
Assert-Equal 'Wed 18 Nov, 10am' $one[0] 'one hour serves the first slot'
Assert-Equal 'Thurs 19 Nov, 10am' $one[1] 'and the second'
$env:CHASE_SLOT_HOURS = '11:00,15:30'

$d = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'refusal' -Now $tue
Assert-True ($d.Text -and -not $d.Reason) 'a refusal draft is made'
Assert-True ($d.Text -notmatch 'Keying and matching|reads supplier invoices') 'it does not repeat the WhatsApp angle'
Assert-True ($d.Text -match 'rolling cash forecast' -and $d.Text -notmatch 'tag costs') 'it leads with an angle sent on no channel (the email angle is already used)'
Assert-True ($d.Text -match 'Wed 18 Nov, 11am' -and $d.Text -match 'Thurs 19 Nov, 3:30pm') 'it carries the two slots'
Assert-True ($d.Text -match '30-minute') 'it asks for the 30-minute review'
Assert-True ($d.Text.Length -lt 450) 'it is short'
Assert-True ($d.Text -notmatch '(?i)would you like to know more') 'it never repeats the opener question'

$src = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'source' -Now $tue
Assert-True ($src.Text -match '^Hello,\s+Your number is listed in the public contractor registry') 'a source draft opens with where the number came from'
Assert-True ($src.Text -notmatch '(?i)stop|opt out|unsubscribe') 'a source draft has no stop offer'
Assert-True ($src.Text -match '30-minute') 'a source draft still asks for the review'

$ctx = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'context' -Now $tue
Assert-True ($ctx.Text -match 'Letitia' -and $ctx.Text -match 'accounting firm') 'a context draft says who we are'
Assert-True ($ctx.Text -match '30-minute') 'and asks for the review'

$stop = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'stop' -Now $tue
Assert-True ($stop.Text -match '(?i)understood' -and $stop.Text -notmatch 'Wed 18 Nov') 'a stop draft is a last touch with no slots'

# Every other angle already sent: the WhatsApp angle is never reused and the draft is withheld.
Add-SendFixture call 'K1'; Add-SendFixture linkedin 'K1'
$none = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'refusal' -Now $tue
Assert-True ($none.Text -and $none.Text -notmatch 'Keying and matching|reads supplier invoices') 'with all angles sent it still never repeats the WhatsApp angle'

# A lane without chase_lines or chase_source.
$lane2 = Join-Path $ws 'lanes/b'; New-Item -ItemType Directory $lane2 -Force | Out-Null
Set-Content "$lane2/lane.md" "reply_owner: Letitia" -Encoding utf8
$nl = New-ChaseDraft -LaneDir $lane2 -Key 'K9' -Class 'refusal' -Now $tue
Assert-True (-not $nl.Text -and $nl.Reason -match 'chase_lines') 'a lane without chase_lines gets no draft and a reason'
$ns = New-ChaseDraft -LaneDir $lane -Key 'K1' -Class 'source' -Now $tue
Assert-True ($ns.Text) 'a lane with chase_source drafts a source reply'
Set-Content "$lane2/lane.md" "reply_owner: Letitia`nchase_lines:`n- Keying and matching: We read invoices." -Encoding utf8
$nsrc = New-ChaseDraft -LaneDir $lane2 -Key 'K9' -Class 'source' -Now $tue
Assert-True (-not $nsrc.Text -and $nsrc.Reason -match 'chase_source') 'a lane without chase_source gets no source draft and a reason'

Remove-Item Env:CHASE_SLOT_HOURS
Complete-Test
