# Tests for the hook arm assignment and the hook incident log in scripts/prospect-engine/Register.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

function New-ArmLane([string[]]$LaneMd, [int]$Companies) {
    $lane = New-TestLane
    Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value $LaneMd
    foreach ($n in 1..$Companies) { Add-Company $lane @{ key = "UEN:T00TEST$n"; uen = "T00TEST$n"; name = "Co $n" } }
    $lane
}
$keys = { param($from, $to) @($from..$to | ForEach-Object { "UEN:T00TEST$_" }) }

$off = New-ArmLane @('reply_owner: Test Owner') 5
Set-HookArms $off (& $keys 1 5)
Assert-Equal 0 (Get-HookArms $off).Count 'a lane without hook_test: on assigns no arms'
Assert-True (-not (Test-HookTest (New-TestLane))) 'a lane with no lane.md has the test off'

$on = New-ArmLane @('reply_owner: Test Owner', 'hook_test: on') 60
$worst = 0
foreach ($from in 1, 7, 13, 19, 25, 31, 37, 43, 49, 55) {
    Set-HookArms $on (& $keys $from ($from + 5))
    $arms = Get-HookArms $on
    $a = @($arms.Values | Where-Object { $_ -eq 'A' }).Count; $b = @($arms.Values | Where-Object { $_ -eq 'B' }).Count
    $worst = [Math]::Max($worst, [Math]::Abs($a - $b))
}
$arms = Get-HookArms $on
Assert-Equal 60 $arms.Count 'every company gets an arm'
Assert-True ($worst -le 2) "the arms never differ by more than 2 (worst $worst)"
Assert-True (@($arms.Values | Where-Object { $_ -notin 'A', 'B' }).Count -eq 0) 'an arm is A or B'
$before = ($arms.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ';'
Set-HookArms $on (& $keys 1 60)
Assert-Equal $before (((Get-HookArms $on).GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name)=$($_.Value)" }) -join ';') 'a company keeps its arm when assigned again'
Set-HookArms $on @('UEN:NOSUCH')
Assert-Equal 60 (Get-HookArms $on).Count 'an unknown key is skipped'

Add-HookIncident $on 'UEN:T00TEST1' whatsapp blocked
Add-HookIncident $on 'UEN:T00TEST1' email reported
$inc = @(Get-HookIncident $on)
Assert-Equal 2 $inc.Count 'each incident is one row'
Assert-Equal 'time,key,channel,kind' ((Get-Content (Join-Path $on 'hook-incidents.csv') -TotalCount 1) -replace '"', '') 'incident columns'
Assert-Equal 'whatsapp' $inc[0].channel 'the channel is stored'
Assert-Throws { Add-HookIncident $on 'UEN:T00TEST1' sms blocked } 'an unknown channel is refused'
Assert-Equal 0 @(Get-HookIncident (New-TestLane)).Count 'a lane with no incidents has none'

Complete-Test
