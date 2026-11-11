# Tests for the hook arms (A, B+, B-), Set-HookArm.ps1 and the hook incident log in scripts/prospect-engine/Register.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
$script = Join-Path $PSScriptRoot '..\scripts\prospect-engine\Set-HookArm.ps1'

$lane = New-TestLane
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value 'reply_owner: Test Owner'
foreach ($n in 1..12) { Add-Company $lane @{ key = "UEN:T00TEST$n"; uen = "T00TEST$n"; name = "Co $n" } }

Assert-Equal 'A,B+,B-' ((Get-HookArmList) -join ',') 'the arm list is A, B+, B-'
foreach ($bad in 'B', 'a', 'b+', 'C', '', 'B+ ') {
    Assert-Throws { Update-Company $lane 'UEN:T00TEST1' @{ hook_arm = $bad } } "hook_arm '$bad' is rejected on write"
    Assert-Throws { Add-Company $lane @{ key = "UEN:BAD$bad"; name = 'Bad'; hook_arm = $bad } } "a new company with hook_arm '$bad' is rejected"
}
Assert-Equal '' (Get-Company $lane 'UEN:T00TEST1').hook_arm 'a rejected write changes nothing'
Assert-True (-not ($cmd = Get-Command $script).Parameters.ContainsKey('Arm')) 'Set-HookArm.ps1 takes no arm from its caller'

# Turn-taking between A and B+ (fewer assigned first, tie to A); B- only when a negative source was found.
$got = @(foreach ($n in 1..6) { & $script -LaneDir $lane -Key "UEN:T00TEST$n" })
Assert-Equal 'A,B+,A,B+,A,B+' ($got -join ',') 'without a negative source the arms take turns A, B+'
Assert-Equal 'B-' (& $script -LaneDir $lane -Key 'UEN:T00TEST7' -NegativeSourceFound) 'a negative source found gives B-'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST8') 'B- does not change the A/B+ turn (tie goes to A)'
Assert-Equal 'B+' (& $script -LaneDir $lane -Key 'UEN:T00TEST9') 'then B+'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST1' -NegativeSourceFound) 'a prospect with an arm keeps it'
Assert-Equal 'B-' (& $script -LaneDir $lane -Key 'UEN:T00TEST7') 'a B- prospect keeps B- without the switch'
Assert-Equal 'A' (Get-Company $lane 'UEN:T00TEST1').hook_arm 'the kept arm is unchanged in the register'
Assert-Throws { & $script -LaneDir $lane -Key 'UEN:NOSUCH' } 'an unknown key is refused'

# A stale arm outside the list (an old 'B') is not an arm: Get-HookArms skips it and Set-HookArm replaces it.
$csv = Join-Path $lane 'prospects.csv'
$rows = @(Import-Csv $csv); ($rows | Where-Object key -EQ 'UEN:T00TEST10').hook_arm = 'B'; $rows | Export-Csv $csv -NoTypeInformation -Encoding utf8
Assert-True (-not (Get-HookArms $lane).ContainsKey('UEN:T00TEST10')) 'an invalid stored arm is not reported as an arm'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST10') 'an invalid stored arm is replaced by turn-taking'
Assert-Equal 10 (Get-HookArms $lane).Count 'every assigned company has one valid arm'

Add-HookIncident $lane 'UEN:T00TEST1' whatsapp blocked
Add-HookIncident $lane 'UEN:T00TEST1' email reported
$inc = @(Get-HookIncident $lane)
Assert-Equal 2 $inc.Count 'each incident is one row'
Assert-Equal 'time,key,channel,kind' ((Get-Content (Join-Path $lane 'hook-incidents.csv') -TotalCount 1) -replace '"', '') 'incident columns'
Assert-Equal 'whatsapp' $inc[0].channel 'the channel is stored'
Assert-Throws { Add-HookIncident $lane 'UEN:T00TEST1' sms blocked } 'an unknown channel is refused'
Assert-Equal 0 @(Get-HookIncident (New-TestLane)).Count 'a lane with no incidents has none'

Complete-Test
