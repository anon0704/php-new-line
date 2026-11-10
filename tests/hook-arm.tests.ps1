# Tests for Get-HookArm and the hook incident log in scripts/prospect-engine/Register.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force

$on = New-TestLane
Set-Content (Join-Path $on 'lane.md') -Encoding utf8 -Value @('reply_owner: Test Owner', 'hook_test: on')
Assert-Equal 'B' (Get-HookArm $on 'UEN:T00TEST4') 'a UEN ending in an even digit gets arm B'
Assert-Equal 'A' (Get-HookArm $on 'UEN:T00TEST7') 'a UEN ending in an odd digit gets arm A'
Assert-Equal 'B' (Get-HookArm $on 'UEN:200704764K') 'a UEN ending in a letter uses its last digit'
Assert-Equal $null (Get-HookArm $on 'NAME:EXAMPLE TRADING') 'a key with no UEN has no arm'
Assert-Throws { Get-HookArm $on 'UEN:ABCDEFG' } 'a UEN with no digit throws'

Assert-Equal 'B' (Get-KeyArm 'UEN:200704764K') 'Get-KeyArm gives the arm without reading the lane'
Assert-Equal $null (Get-KeyArm 'NAME:EXAMPLE') 'Get-KeyArm gives nothing for a key with no UEN'
Assert-Equal $null (Get-KeyArm 'UEN:ABCDEFG') 'Get-KeyArm gives nothing for a UEN with no digit'

$off = New-TestLane
Set-Content (Join-Path $off 'lane.md') -Encoding utf8 -Value @('reply_owner: Test Owner')
Assert-Equal $null (Get-HookArm $off 'UEN:T00TEST4') 'a lane.md without the line has the test off'
Assert-Equal $null (Get-HookArm (New-TestLane) 'UEN:T00TEST4') 'a lane with no lane.md has the test off'
Set-Content (Join-Path $off 'lane.md') -Encoding utf8 -Value @('hook_test: off')
Assert-Equal $null (Get-HookArm $off 'UEN:T00TEST4') 'hook_test: off is off'

Add-HookIncident $on 'UEN:T00TEST4' whatsapp blocked
Add-HookIncident $on 'UEN:T00TEST4' email reported
$inc = @(Get-HookIncident $on)
Assert-Equal 2 $inc.Count 'each incident is one row'
Assert-Equal 'time,key,channel,kind' ((Get-Content (Join-Path $on 'hook-incidents.csv') -TotalCount 1) -replace '"', '') 'incident columns'
Assert-Equal 'whatsapp' $inc[0].channel 'the channel is stored'
Assert-Throws { Add-HookIncident $on 'UEN:T00TEST4' sms blocked } 'an unknown channel is refused'
Assert-Equal 0 @(Get-HookIncident (New-TestLane)).Count 'a lane with no incidents has none'

Complete-Test
