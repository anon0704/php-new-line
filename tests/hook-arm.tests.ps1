# Tests for the hook arms (A, B+, B-), Set-HookArm.ps1 and the hook incident log in scripts/prospect-engine/Register.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force
$script = Join-Path $PSScriptRoot '..\scripts\prospect-engine\Set-HookArm.ps1'

$lane = New-TestLane
Set-Content (Join-Path $lane 'lane.md') -Encoding utf8 -Value 'reply_owner: Test Owner'
foreach ($n in 1..12) { Add-Company $lane @{ key = "UEN:T00TEST$n"; uen = "T00TEST$n"; name = "Co $n" } }

Assert-Equal 'A,B+,B-' ((Get-HookArmList) -join ',') 'the arm list is A, B+, B-'
foreach ($any in 'A', 'B+', 'B-', 'B', 'a', '') {
    Assert-Throws { Update-Company $lane 'UEN:T00TEST1' @{ hook_arm = $any } } "Update-Company refuses hook_arm '$any'"
    Assert-Throws { Add-Company $lane @{ key = "UEN:BAD$any"; name = 'Bad'; hook_arm = $any } } "Add-Company refuses hook_arm '$any'"
}
Assert-Equal '' (Get-Company $lane 'UEN:T00TEST1').hook_arm 'a rejected write changes nothing'
Assert-True (-not ($cmd = Get-Command $script).Parameters.ContainsKey('Arm')) 'Set-HookArm.ps1 takes no arm from its caller'

# Turn-taking between A and B+ (fewer assigned first, tie to A); B- only when a negative source was found.
$got = @(foreach ($n in 1..6) { & $script -LaneDir $lane -Key "UEN:T00TEST$n" -PositiveFactFound })
Assert-Equal 'A,B+,A,B+,A,B+' ($got -join ',') 'with a positive fact and no negative source the arms take turns A, B+'
Assert-Equal 'B-' (& $script -LaneDir $lane -Key 'UEN:T00TEST7' -NegativeSourceFound) 'a negative source found gives B-'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST8' -PositiveFactFound) 'B- does not change the A/B+ turn (tie goes to A)'
Assert-Equal 'B+' (& $script -LaneDir $lane -Key 'UEN:T00TEST9' -PositiveFactFound) 'then B+'
# Now A has 4, B+ has 3: B+ lags. Neither switch is always A; a positive fact takes the lagging arm.
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST11') 'neither switch gives A even when B+ is the lagging arm'
Assert-Equal 'B+' (& $script -LaneDir $lane -Key 'UEN:T00TEST12' -PositiveFactFound) 'a positive fact with B+ lagging gives B+'
$tl = New-TestLane
foreach ($k in 'L1', 'L2', 'L3') { Add-Company $tl @{ key = "UEN:T00$k"; uen = "T00$k"; name = "Co $k" } }
Set-TestHookArm $tl @{ 'UEN:T00L1' = 'B+' }
Assert-Equal 'A' (& $script -LaneDir $tl -Key 'UEN:T00L2' -PositiveFactFound) 'a positive fact with A lagging gives A'
Assert-Equal 'B-' (& $script -LaneDir $tl -Key 'UEN:T00L3' -NegativeSourceFound -PositiveFactFound) 'a negative source gives B- even with a positive fact'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST1' -NegativeSourceFound) 'a prospect with an arm keeps it'
Assert-Equal 'B-' (& $script -LaneDir $lane -Key 'UEN:T00TEST7') 'a B- prospect keeps B- without the switch'
Assert-Equal 'A' (Get-Company $lane 'UEN:T00TEST1').hook_arm 'the kept arm is unchanged in the register'
Assert-Throws { & $script -LaneDir $lane -Key 'UEN:NOSUCH' } 'an unknown key is refused'

# A stale arm outside the list (an old 'B') is not an arm: Get-HookArms skips it and Set-HookArm replaces it.
$csv = Join-Path $lane 'prospects.csv'
$rows = @(Import-Csv $csv); ($rows | Where-Object key -EQ 'UEN:T00TEST10').hook_arm = 'B'; $rows | Export-Csv $csv -NoTypeInformation -Encoding utf8
Assert-True (-not (Get-HookArms $lane).ContainsKey('UEN:T00TEST10')) 'an invalid stored arm is not reported as an arm'
Assert-Equal 'A' (& $script -LaneDir $lane -Key 'UEN:T00TEST10') 'an invalid stored arm is replaced by turn-taking'
Assert-Equal 12 (Get-HookArms $lane).Count 'every assigned company has one valid arm'

# B- is refused once a prospect has an approval or is past pack-ready, so an old approval never covers a B- send.
$g = New-TestLane
foreach ($k in 'G1', 'G2', 'G3', 'G4') { Add-Company $g @{ key = "UEN:T00$k"; uen = "T00$k"; name = "Co $k" } }
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved') { Set-ProspectStatus $g 'UEN:T00G1' $s -Actor agent }
$slug2 = Get-ProspectSlug (Get-Company $g 'UEN:T00G2')
[pscustomobject]@{ time = '2026-11-01T09:00:00'; item = "prospects/$slug2/outbox/email.txt"; version = 'email.txt@x'; decision = 'approved'; note = '' } | Export-Csv (Join-Path $g 'approvals.csv') -NoTypeInformation -Encoding utf8
$slug3 = Get-ProspectSlug (Get-Company $g 'UEN:T00G3')
[pscustomobject]@{ time = '2026-11-01T09:00:00'; item = "prospects/$slug3/outbox/email.txt"; version = 'email.txt@x'; decision = 'rejected'; note = '' } | Export-Csv (Join-Path $g 'approvals.csv') -Append -NoTypeInformation -Encoding utf8
Assert-Throws { & $script -LaneDir $g -Key 'UEN:T00G1' -NegativeSourceFound } 'B- is refused past pack-ready'
Assert-Throws { & $script -LaneDir $g -Key 'UEN:T00G2' -NegativeSourceFound } 'B- is refused with an approved row in approvals.csv'
Assert-Equal '' (Get-Company $g 'UEN:T00G2').hook_arm 'a refused B- writes nothing'
Assert-Equal 'B-' (& $script -LaneDir $g -Key 'UEN:T00G3' -NegativeSourceFound) 'a rejected row alone does not block B-'
Assert-Equal 'A' (& $script -LaneDir $g -Key 'UEN:T00G1') 'an approved prospect can still take a turn-taking arm'

# -Migrate: legacy B -> B+; no arm and pack-ready or further, queued or logged -> A; the rest stay blank; never B-.
$m = New-TestLane
foreach ($k in 'M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7') { Add-Company $m @{ key = "UEN:T00$k"; uen = "T00$k"; name = "Co $k" } }
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $m 'UEN:T00M2' $s -Actor agent }
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready') { Set-ProspectStatus $m 'UEN:T00M3' $s -Actor agent; Set-ProspectStatus $m 'UEN:T00M4' $s -Actor agent }
foreach ($s in 'qualified', 'selected') { Set-ProspectStatus $m 'UEN:T00M7' $s -Actor agent }
Set-TestHookArm $m @{ 'UEN:T00M1' = 'B'; 'UEN:T00M6' = 'B-' }
[pscustomobject]@{ key = 'UEN:T00M3'; folder = 'x'; channel = 'email'; file = 'outbox/email.txt'; due = ''; note = '' } | Export-Csv (Join-Path $m 'send-queue.csv') -NoTypeInformation -Encoding utf8
[pscustomobject]@{ time = '2026-11-01T09:00:00'; key = 'UEN:T00M5'; result = 'sent' } | Export-Csv (Join-Path $m 'sends-whatsapp.csv') -NoTypeInformation -Encoding utf8
$res = & $script -LaneDir $m -Migrate
Assert-Equal '1,4,1' "$($res.BToBPlus),$($res.BlankToA),$($res.LeftBlank)" 'the migration returns its counts'
$arms = Get-HookArms $m
Assert-Equal 'B+|A|A|A|A|B-|' (('M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7' | ForEach-Object { $arms["UEN:T00$_"] }) -join '|') 'B to B+; pack-ready or further, queued or logged to A; B- kept; an earlier stage stays blank'
Assert-True (-not (Get-Command $script).Parameters['Migrate'].ParameterSets.ContainsKey('One')) '-Migrate takes no key and no arm'

# A merge never carries B- onto a kept row that is approved or past pack-ready; other arms still carry over.
$mg = New-TestLane
foreach ($k in 'K1', 'D1', 'K2', 'D2', 'K3', 'D3') { Add-Company $mg @{ key = "UEN:T00$k"; uen = "T00$k"; name = "Co $k" } }
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved') { Set-ProspectStatus $mg 'UEN:T00K1' $s -Actor agent; Set-ProspectStatus $mg 'UEN:T00K2' $s -Actor agent }
Set-TestHookArm $mg @{ 'UEN:T00D1' = 'B-'; 'UEN:T00D2' = 'B+'; 'UEN:T00D3' = 'B-' }
Merge-Company $mg 'UEN:T00K1' 'UEN:T00D1'
Assert-Equal '' (Get-Company $mg 'UEN:T00K1').hook_arm 'B- is not merged onto an approved row'
Merge-Company $mg 'UEN:T00K2' 'UEN:T00D2'
Assert-Equal 'B+' (Get-Company $mg 'UEN:T00K2').hook_arm 'B+ is merged onto an approved row'
Merge-Company $mg 'UEN:T00K3' 'UEN:T00D3'
Assert-Equal 'B-' (Get-Company $mg 'UEN:T00K3').hook_arm 'B- is merged onto a row with no approval'
Add-Company $mg @{ key = 'UEN:T00K4'; uen = 'T00K4'; name = 'Co K4' }; Add-Company $mg @{ key = 'UEN:T00D4'; uen = 'T00D4'; name = 'Co D4' }
foreach ($s in 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved', 'sent') { Set-ProspectStatus $mg 'UEN:T00D4' $s -Actor agent }
Set-TestHookArm $mg @{ 'UEN:T00D4' = 'B-' }
Merge-Company $mg 'UEN:T00K4' 'UEN:T00D4'
Assert-Equal 'sent|B-' "$((Get-Company $mg 'UEN:T00K4').status)|$((Get-Company $mg 'UEN:T00K4').hook_arm)" 'a sent B- company merged into an earlier-stage row keeps B-'

# Parallel collateral-prep runs: a lane lock held briefly by another run is waited for, and two racing assignments both land.
$p = New-TestLane
foreach ($k in 'P1', 'P2', 'P3') { Add-Company $p @{ key = "UEN:T00$k"; uen = "T00$k"; name = "Co $k" } }
$mod = Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1'
$holder = Start-Job { param($m, $l) Import-Module $m; Start-RegisterBatch $l; 'held'; Start-Sleep -Milliseconds 1500; Complete-RegisterBatch } -ArgumentList $mod, $p
while (-not @(Receive-Job $holder -Keep).Count) { Start-Sleep -Milliseconds 50 }
Assert-Equal 'A' (& $script -LaneDir $p -Key 'UEN:T00P1') 'a lock held briefly by another run is waited for'
$holder | Wait-Job | Remove-Job
$race = foreach ($k in 'P2', 'P3') { Start-Job { param($s, $l, $k) & $s -LaneDir $l -Key "UEN:T00$k" } -ArgumentList (Resolve-Path $script).Path, $p, $k }
$out = @($race | Wait-Job | Receive-Job -ErrorAction SilentlyContinue); $race | Remove-Job
Assert-Equal 3 (Get-HookArms $p).Count "two racing assignments both land ($($out -join ','))"

Add-HookIncident $lane 'UEN:T00TEST1' whatsapp blocked
Add-HookIncident $lane 'UEN:T00TEST1' email reported
$inc = @(Get-HookIncident $lane)
Assert-Equal 2 $inc.Count 'each incident is one row'
Assert-Equal 'time,key,channel,kind' ((Get-Content (Join-Path $lane 'hook-incidents.csv') -TotalCount 1) -replace '"', '') 'incident columns'
Assert-Equal 'whatsapp' $inc[0].channel 'the channel is stored'
Assert-Throws { Add-HookIncident $lane 'UEN:T00TEST1' sms blocked } 'an unknown channel is refused'
Assert-Equal 0 @(Get-HookIncident (New-TestLane)).Count 'a lane with no incidents has none'

Complete-Test
