# Tests for scripts/outreach-send/TimeoutPings.psm1 with a mocked caller. Nothing is sent.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\TimeoutPings.psm1') -Force

$ws = New-TestLane
$lane = Join-Path $ws 'lanes/a'; New-Item -ItemType Directory $lane -Force | Out-Null
$script:msgs = @()
$catch = { param($t) $script:msgs += $t }
Assert-Equal $null (Send-TimeoutPings $ws -Now ([datetime]'2026-11-02T15:00:00') -Caller $catch) 'no ping when nothing is unknown'

@(
    [pscustomobject]@{ time = '2026-11-02T14:10:00'; key = 'K1'; folder = 'example-one'; account = ''; recipient = ''; file = ''; hash = ''; result = 'attempting'; error = '' }
    [pscustomobject]@{ time = '2026-11-02T14:11:00'; key = 'K1'; folder = 'example-one'; account = ''; recipient = ''; file = ''; hash = ''; result = 'unknown'; error = 'timed out' }
) | Export-Csv "$lane/sends-whatsapp.csv" -NoTypeInformation

$m = Send-TimeoutPings $ws -Now ([datetime]'2026-11-02T15:00:00') -Caller $catch
Assert-Equal 1 $script:msgs.Count 'one message for the open sends'
Assert-True ($m -match 'example-one \(whatsapp\)') 'it names the prospect and channel'
Assert-Equal $null (Send-TimeoutPings $ws -Now ([datetime]'2026-11-02T08:00:00') -Caller $catch) 'no ping before 9:00'
Assert-True ([bool](Send-TimeoutPings $ws -Now ([datetime]'2026-11-02T23:00:00') -Caller $catch)) 'a ping at 23:00'

# Dated reminder: sent once, on or after its date, never before.
$ws2 = New-TestLane
$lane2 = Join-Path $ws2 'lanes/jp'; New-Item -ItemType Directory $lane2 -Force | Out-Null
Set-Content "$lane2/lane.md" "other: x`nreminder: 2026-12-07 Renew Sales Navigator."
$script:msgs = @()
Send-TimeoutPings $ws2 -Now ([datetime]'2026-12-06T10:00:00') -Caller $catch | Out-Null
Assert-Equal 0 $script:msgs.Count 'reminder not sent before its date'
Send-TimeoutPings $ws2 -Now ([datetime]'2026-12-07T10:00:00') -Caller $catch | Out-Null
Assert-Equal 1 $script:msgs.Count 'due reminder sent'
Assert-Equal 'Renew Sales Navigator.' $script:msgs[0] 'it sends the reminder text'
Assert-True (Test-Path "$ws2/reminder-sent-jp-2026-12-07") 'it stamps the reminder'
Send-TimeoutPings $ws2 -Now ([datetime]'2026-12-07T11:00:00') -Caller $catch | Out-Null
Send-TimeoutPings $ws2 -Now ([datetime]'2026-12-08T11:00:00') -Caller $catch | Out-Null
Assert-Equal 1 $script:msgs.Count 'a later run does not resend'
$ws3 = New-TestLane
New-Item -ItemType Directory (Join-Path $ws3 'lanes/jp') -Force | Out-Null
Set-Content (Join-Path $ws3 'lanes/jp/lane.md') 'other: x'
$script:msgs = @()
Send-TimeoutPings $ws3 -Now ([datetime]'2026-12-07T10:00:00') -Caller $catch | Out-Null
Assert-Equal 0 $script:msgs.Count 'no reminder line sends nothing'

# The watch alert: one message when the problems change, again after 4 hours, plain topics only.
$stA = Join-Path (New-TestLane) 'alert.json'
$repA = [pscustomobject]@{ sent = 6; cap = 27; projected = 10; problems = @('today can reach only 10 of 27', 'unresolved email send: lane UEN:123 since 2026-11-28T19:17:19', 'bca-contractors UEN:9 whatsapp refused: No To line in C:\\x\\y.txt') }
$script:sentA = @()
$pingA = { param($t) $script:sentA += $t }
$textA = Send-WatchAlert -Report $repA -StateFile $stA -Now ([datetime]'2026-12-02T11:00:00') -Caller $pingA
Assert-Equal 1 $script:sentA.Count 'a new problem set is sent once'
Assert-True ([bool]($textA -match '6 of 27 sent, 10 can go today')) 'with the counts'
Assert-True ($textA -notmatch 'UEN|C:|2026-11-28') 'and no company, key, path or time from a problem'
Send-WatchAlert -Report $repA -StateFile $stA -Now ([datetime]'2026-12-02T13:00:00') -Caller $pingA | Out-Null
Assert-Equal 1 $script:sentA.Count 'the same problems two hours later are not sent again'
Send-WatchAlert -Report $repA -StateFile $stA -Now ([datetime]'2026-12-02T15:30:00') -Caller $pingA | Out-Null
Assert-Equal 2 $script:sentA.Count 'but are after four hours'
$repA.problems = @('the refill loop is not running (its log ends: stop)')
Send-WatchAlert -Report $repA -StateFile $stA -Now ([datetime]'2026-12-02T15:40:00') -Caller $pingA | Out-Null
Assert-Equal 3 $script:sentA.Count 'a changed problem set is sent at once'
$repA.problems = @()
Send-WatchAlert -Report $repA -StateFile $stA -Now ([datetime]'2026-12-02T15:50:00') -Caller $pingA | Out-Null
Assert-Equal 3 $script:sentA.Count 'no problems send nothing'

$script:msgs = @(); Send-TimeoutPings -WorkspaceDir 'Q:/none' -Now ([datetime]'2026-12-07T10:00:00') -Caller { param($t) $script:msgs += $t } | Out-Null
Assert-True ($script:msgs.Count -eq 1 -and $script:msgs[0] -match 'workspace drive') 'a missing workspace drive is told'

# The reply desk not reading WhatsApp for 30 minutes is the one fault it cannot report itself.
$ws4 = New-TestLane
Set-Content "$ws4/reply-desk-last-run" ([DateTimeOffset]::new([datetime]'2026-12-07T09:45:00', [timespan]::FromHours(8)).ToUnixTimeSeconds())
$script:msgs = @()
Send-TimeoutPings $ws4 -Now ([datetime]'2026-12-07T10:00:00') -Caller $catch | Out-Null
Assert-Equal 0 $script:msgs.Count 'a desk that ran 15 minutes ago is fine'
Send-TimeoutPings $ws4 -Now ([datetime]'2026-12-07T11:00:00') -Caller $catch | Out-Null
Assert-True ($script:msgs.Count -eq 1 -and $script:msgs[0] -match 'reply desk') 'a silent one is told'

Complete-Test
