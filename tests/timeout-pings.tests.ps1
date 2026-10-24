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
Complete-Test
