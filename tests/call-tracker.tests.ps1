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
function Get-Sheet([string]$Name = 'call-tracker') { @(Import-Csv (Join-Path $ws "$Name.csv")) }
function Set-Row([string]$Name, [string]$Company, [hashtable]$Values) {
    $rows = Get-Sheet $Name
    foreach ($k in $Values.Keys) { ($rows | Where-Object company -EQ $Company).$k = $Values[$k] }
    $rows | Export-Csv (Join-Path $ws "$Name.csv")
}
function Get-Row([string]$Name, [string]$Company) { Get-Sheet $Name | Where-Object company -EQ $Company }
function Get-Logged([string]$Key) { @(Import-Csv (Join-Path $lane 'sends-call.csv') | Where-Object { $_.result -eq 'sent' -and $_.key -eq $Key }) }

$a = New-Prospect '111A' 'Alpha Co' 'sent' '6111 2222'
New-Prospect '222B' 'Beta Co' 'approved' '+65 9333 4444' | Out-Null
New-Prospect '333C' 'Gamma Co' 'sent' '6555 6666' | Out-Null
New-Prospect '444D' 'Delta Co' 'sent' '6777 8888' | Out-Null
Set-ProspectStatus $lane 'UEN:333C' 'closed' -Actor engine

Assert-Equal '+65 6111 2222' (Get-CallNumber "## First-call script`nTo: 6111 2222") 'number is read after the heading'
Assert-Equal '' (Get-CallNumber "To: 6111 2222") 'no heading, no number'

$r = Update-CallTracker -WorkspaceDir $ws
$csv = Get-Sheet
Assert-Equal 3 $r.Rows 'closed prospect is left out'
Assert-Equal $a $csv[0].folder 'sent comes first, with the full folder path'
Assert-Equal 'Beta Co' $csv[2].company 'approved comes after sent'
Assert-True ([IO.File]::ReadAllBytes((Join-Path $ws 'call-tracker.csv'))[0] -eq 0xEF) 'sheet has a BOM so Excel reads it as UTF-8'

# She records a call; the refresh keeps it, logs it once and marks it.
Set-Row 'call-tracker' 'Alpha Co' @{ outcome = 'voicemail'; note = 'left msg' }
Set-Row 'call-tracker' 'Beta Co' @{ outcome = 'maybe' }
$r = Update-CallTracker -WorkspaceDir $ws
Assert-Equal 'voicemail' (Get-Row 'call-tracker' 'Alpha Co').logged 'typed outcome is logged'
Assert-Equal 'left msg' (Get-Row 'call-tracker' 'Alpha Co').note 'her note is kept'
Assert-True ([bool]($r.Notes -match 'not an outcome code')) 'a bad code is reported'
Assert-Equal '' (Get-Row 'call-tracker' 'Beta Co').logged 'a bad code is not logged'
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 1 (Get-Logged 'UEN:111A').Count 'a call is logged only once'
Assert-Equal 'voicemail: left msg' (Get-Logged 'UEN:111A')[0].error 'log holds code and note'

# A second call on the same company is logged too.
Set-Row 'call-tracker' 'Alpha Co' @{ outcome = 'callback' }
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 2 (Get-Logged 'UEN:111A').Count 'a second call is logged'
Assert-Equal 'Alpha Co' (Get-Sheet)[0].company 'a call-back goes to the top'

# meeting books the meeting.
Set-Row 'call-tracker' 'Beta Co' @{ outcome = 'meeting' }
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'meeting-booked' (Get-Company $lane 'UEN:222B').status 'meeting books the meeting'

# A call already in the log seeds a new tracker row.
Remove-Item (Join-Path $ws 'call-tracker.csv')
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'callback' (Get-Row 'call-tracker' 'Alpha Co').outcome 'seeded from the call log'

# Two callers: each gets an own sheet, rows split evenly, typed values carried over.
Set-Content (Join-Path $ws 'callers.txt') -Value 'Ann', 'Bob'
Update-CallTracker -WorkspaceDir $ws | Out-Null
$ann = Get-Sheet 'call-sheet-Ann'; $bob = Get-Sheet 'call-sheet-Bob'
Assert-Equal 2 ($ann.Count + $bob.Count) 'every row is on one caller sheet'
Assert-True ($ann.Count -eq 1 -and $bob.Count -eq 1) 'open rows are split evenly'
Assert-Equal 'callback' (Get-Row 'call-tracker' 'Alpha Co').outcome 'typed values carry over'
$who = (Get-Row 'call-tracker' 'Delta Co').caller
Set-Row "call-sheet-$who" 'Delta Co' @{ outcome = 'no-answer' }
Set-Row 'call-tracker' 'Delta Co' @{ outcome = 'spoke' }
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'no-answer' (Get-Row 'call-tracker' 'Delta Co').outcome "the caller's sheet wins over the overview"
Assert-Equal $who (Get-Row 'call-tracker' 'Delta Co').caller 'a row keeps its caller'
Assert-Equal 1 (Get-Logged 'UEN:444D').Count 'a caller sheet entry is logged once'

# A blank row Excel leaves behind is ignored.
Add-Content (Join-Path $ws "call-sheet-$who.csv") -Value ',,,,,,,,,,'
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'no-answer' (Get-Row 'call-tracker' 'Delta Co').outcome 'a blank row does not stop the refresh'

# A caller taken off callers.txt keeps what they typed; the row moves to a current caller.
Set-Row "call-sheet-$who" 'Delta Co' @{ outcome = 'voicemail' }
Set-Content (Join-Path $ws 'callers.txt') -Value 'Cat'
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'voicemail' (Get-Row 'call-tracker' 'Delta Co').outcome 'a removed caller''s entry is kept'
Assert-Equal 'Cat' (Get-Row 'call-tracker' 'Delta Co').caller 'the row moves to a current caller'
Assert-Equal 2 (Get-Logged 'UEN:444D').Count 'and is logged'
Set-Row 'call-sheet-Cat' 'Delta Co' @{ outcome = 'spoke' }
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'spoke' (Get-Row 'call-tracker' 'Delta Co').outcome 'a current caller wins over an old sheet'
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 3 (Get-Logged 'UEN:444D').Count 'an old sheet does not log its call again'

# Back to one sheet: old caller sheets never override the overview.
Remove-Item (Join-Path $ws 'callers.txt')
Set-Row 'call-tracker' 'Delta Co' @{ outcome = 'gatekeeper' }
Update-CallTracker -WorkspaceDir $ws | Out-Null
Assert-Equal 'gatekeeper' (Get-Row 'call-tracker' 'Delta Co').outcome 'old sheets do not override call-tracker.csv'
Assert-Equal 4 (Get-Logged 'UEN:444D').Count 'the overview entry is logged'
Set-Content (Join-Path $ws 'callers.txt') -Value 'Cat'
Update-CallTracker -WorkspaceDir $ws | Out-Null
$who = 'Cat'

# An open sheet changes nothing.
$fs = [IO.File]::Open((Join-Path $ws "call-sheet-$who.csv"), 'Open', 'ReadWrite', 'None')
Assert-Throws { Update-CallTracker -WorkspaceDir $ws } 'an open caller sheet stops the refresh'
$fs.Dispose()

Remove-Item -Recurse -Force $ws
if ($script:Failures) { exit 1 }
Write-Host 'All checks passed.'
