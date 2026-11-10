# Tests for scripts/calls/CallTracker.psm1, on invented data only.
. (Join-Path $PSScriptRoot 'TestHelpers.ps1')
Import-Module (Join-Path $PSScriptRoot '..\scripts\calls\CallTracker.psm1') -Force -DisableNameChecking
Import-Module (Join-Path $PSScriptRoot '..\scripts\prospect-engine\Register.psm1') -Force -DisableNameChecking

$ws = New-TestLane
$lane = Join-Path $ws 'lanes/demo'
New-Item -ItemType Directory -Force $lane | Out-Null
Set-Content (Join-Path $lane 'lane.md') -Value 'reply_owner: Tester'
function New-Prospect([string]$Uen, [string]$Name, [string]$Status, [string]$Number) {
    Add-Company $lane @{ key = "UEN:$Uen"; uen = $Uen; name = $Name }
    $path = 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved', 'sent'
    foreach ($s in $path[0..($path.IndexOf($Status))]) { Set-ProspectStatus $lane "UEN:$Uen" $s -Actor engine }
    $dir = Join-Path $lane "prospects/$(Get-ProspectSlug (Get-Company $lane "UEN:$Uen"))"
    New-Item -ItemType Directory -Force $dir | Out-Null
    Set-Content (Join-Path $dir 'contacts.md') -Value "Main line $Number"
    Set-Content (Join-Path $dir 'text-pack.md') -Value "# Pack`n`n## First-call script: x`n`nTo: $Number (main line)`n"
    $dir
}
$a = New-Prospect '111A' 'Alpha Co' 'sent' '6111 2222'
$b = New-Prospect '222B' 'Beta Co' 'approved' '+65 9333 4444'
New-Prospect '333C' 'Gamma Co' 'sent' '6555 6666' | Out-Null
Set-ProspectStatus $lane 'UEN:333C' 'closed' -Actor engine

Assert-Equal '+65 6111 2222' (Get-CallNumber "## First-call script`nTo: 6111 2222") 'number is read after the heading'
Assert-Equal '' (Get-CallNumber "To: 6111 2222") 'no heading, no number'

$r = Update-CallTracker -WorkspaceDir $ws
$csv = @(Import-Csv (Join-Path $ws 'call-tracker.csv'))
Assert-Equal 2 $r.Rows 'closed prospect is left out'
Assert-Equal $a $csv[0].folder 'sent comes first, with the full folder path'
Assert-Equal 'Beta Co' $csv[1].company 'approved comes after sent'

# She records a call; the refresh keeps it, logs it once and marks it.
$csv[0].outcome = 'voicemail'; $csv[0].note = 'left msg'; $csv[1].outcome = 'maybe'
$csv | Export-Csv (Join-Path $ws 'call-tracker.csv') -NoTypeInformation
$r = Update-CallTracker -WorkspaceDir $ws
$csv = @(Import-Csv (Join-Path $ws 'call-tracker.csv'))
Assert-Equal 'voicemail' $csv[0].logged 'typed outcome is logged'
Assert-Equal 'left msg' $csv[0].note 'her note is kept'
Assert-True ([bool]($r.Notes -match 'not an outcome code')) 'a bad code is reported'
Assert-Equal '' $csv[1].logged 'a bad code is not logged'
Update-CallTracker -WorkspaceDir $ws | Out-Null
$logged = @(Import-Csv (Join-Path $lane 'sends-call.csv') | Where-Object result -EQ 'sent')
Assert-Equal 1 $logged.Count 'a call is logged only once'
Assert-Equal 'voicemail: left msg' $logged[0].error 'log holds code and note'

# meeting books the meeting and the row drops off the list.
$csv = @(Import-Csv (Join-Path $ws 'call-tracker.csv')); $csv[1].outcome = 'meeting'
$csv | Export-Csv (Join-Path $ws 'call-tracker.csv') -NoTypeInformation
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'meeting-booked' (Get-Company $lane 'UEN:222B').status 'meeting books the meeting'

# A call already in the log seeds a new tracker row.
Remove-Item (Join-Path $ws 'call-tracker.csv')
Update-CallTracker -WorkspaceDir $ws | Out-Null
$csv = @(Import-Csv (Join-Path $ws 'call-tracker.csv'))
Assert-Equal 'voicemail' $csv[0].outcome 'seeded from the call log'
Assert-Equal 'voicemail' $csv[0].logged 'seeded row is already logged'

# A second call on the same company is logged too.
$csv[0].outcome = 'spoke'; $csv | Export-Csv (Join-Path $ws 'call-tracker.csv') -NoTypeInformation
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 2 @(Import-Csv (Join-Path $lane 'sends-call.csv') | Where-Object { $_.result -eq 'sent' -and $_.key -eq 'UEN:111A' }).Count 'a second call is logged'

# An open file changes nothing.
$fs = [IO.File]::Open((Join-Path $ws 'call-tracker.csv'), 'Open', 'ReadWrite', 'None')
Assert-Throws { Update-CallTracker -WorkspaceDir $ws } 'an open tracker stops the refresh'
$fs.Dispose()

Remove-Item -Recurse -Force $ws
if ($script:Failures) { exit 1 }
