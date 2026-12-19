<#
.SYNOPSIS
    Counts a lane's progress from its status log and projects it against the
    lane's meeting target. Writes control-log.md in the lane folder.
.PARAMETER Deadline
    The meeting-target deadline. Defaults to the lane's `deadline` setting.
#>
param(
    [Parameter(Mandatory)][string]$LaneDir,
    [Nullable[datetime]]$Deadline,
    [datetime]$Today = (Get-Date).Date
)
$ErrorActionPreference = 'Stop'
Import-Module (Join-Path $PSScriptRoot 'Register.psm1') -Force
Import-Module (Join-Path $PSScriptRoot 'LaneSettings.psm1') -Force
$settings = Read-LaneSettings (Join-Path $LaneDir 'lane.md')
if (-not $Deadline) {
    if (-not $settings.deadline) { throw "No deadline: add 'deadline: <yyyy-mm-dd>' to the lane's prospect-collection block." }
    $Deadline = [datetime]$settings.deadline
}
$Deadline = [datetime]$Deadline
$reg = @(Read-Register $LaneDir)
$log = @(Get-StatusLog $LaneDir)
# A reply undone as automatic counts neither as a reply nor as a second send.
$undone = @{}; $log | Where-Object { $_.from -eq 'replied' -and $_.to -eq 'sent' } | ForEach-Object { $undone[$_.key] = [datetime]$_.time }
$log = @($log | Where-Object { -not ($_.from -eq 'replied' -and $_.to -eq 'sent') -and -not ($_.to -eq 'replied' -and $undone[$_.key] -and [datetime]$_.time -le $undone[$_.key]) })

function Get-Ever([string]$Status) { @($log | Where-Object to -EQ $Status | ForEach-Object key | Select-Object -Unique).Count }
$stages = Get-MainPath
$ever = [ordered]@{}; foreach ($s in $stages) { $ever[$s] = Get-Ever $s }
$positive = @($log | Where-Object { $_.to -eq 'replied' -and $_.positive -eq 'yes' } | ForEach-Object key | Select-Object -Unique)
$negative = @($log | Where-Object { $_.to -eq 'replied' -and $_.positive -eq 'no' } | ForEach-Object key | Select-Object -Unique)
$open = @($reg | Where-Object status -In 'qualified', 'selected', 'contacts-found', 'pack-ready', 'approved').Count
$booked = @($reg | Where-Object status -EQ 'meeting-booked').Count
$held = $ever['meeting-held']
$inFlight = @($reg | Where-Object { $_.status -eq 'sent' -or ($_.status -eq 'replied' -and $_.key -notin $negative) }).Count

# Pace of sends: actual when there is history, otherwise the lane's daily target (an estimate).
$sentDates = @($log | Where-Object to -EQ 'sent' | ForEach-Object { ([datetime]$_.time).Date })
$paceNote = 'estimate (lane daily target)'
$pace = [double]$settings.daily_target
if ($sentDates.Count -gt 0) {
    $days = [Math]::Max(1, ($Today - ($sentDates | Sort-Object | Select-Object -First 1)).Days + 1)
    $pace = $sentDates.Count / $days; $paceNote = 'actual'
}
# Sent-to-held rate: actual once a meeting has been held, otherwise the lane's estimate.
$rate = $null; $rateNote = 'unknown: add sent_to_held_rate to lane.md'
if ($held -gt 0 -and $ever['sent'] -gt 0) { $rate = $held / $ever['sent']; $rateNote = 'actual' }
elseif ($settings.sent_to_held_rate) { $rate = [double]$settings.sent_to_held_rate; $rateNote = 'estimate (lane.md)' }

$daysLeft = [Math]::Max(0, ($Deadline.Date - $Today).Days)
$futureSent = [Math]::Min($open, $pace * $daysLeft)
$projected = if ($null -ne $rate) { [Math]::Round($held + $booked + $rate * ($inFlight + $futureSent), 1) } else { $null }
$poolDone = if ($pace -gt 0) { $Today.AddDays([Math]::Ceiling($open / $pace)).ToString('yyyy-MM-dd') } else { 'never at current pace' }

# The same counts per hook arm, from the register's hook_arm.
$armOf = Get-HookArms $LaneDir
$incidents = @(Get-HookIncident $LaneDir)
$keysOf = { param($s) @($log | Where-Object to -EQ $s | ForEach-Object key | Select-Object -Unique) }
$sentK = & $keysOf 'sent'; $repK = & $keysOf 'replied'; $bookK = & $keysOf 'meeting-booked'
$arms = [ordered]@{}
foreach ($a in Get-HookArmList) {
    $in = { param($ks) @($ks | Where-Object { $_ -and $armOf[$_] -ceq $a }).Count }
    $inc = { param($ch) @($incidents | Where-Object { $_.channel -eq $ch -and $armOf[$_.key] -ceq $a }).Count }
    $arms[$a] = [pscustomobject]@{ Reached = (& $in $sentK); Replied = (& $in $repK); NotPositive = (& $in $negative); Booked = (& $in $bookK); WhatsAppIncidents = (& $inc 'whatsapp'); EmailIncidents = (& $inc 'email') }
}

$lines = @("# Control log: $(Split-Path $LaneDir -Leaf)", '', "As of $($Today.ToString('yyyy-MM-dd')).", '', '| Stage | Companies ever reached |', '|---|---|')
foreach ($s in $stages) { $lines += "| $s | $($ever[$s]) |" }
$lines += @('', '| Measure | Value |', '|---|---|',
    "| Positive replies | $($positive.Count) |",
    "| Meetings booked now | $booked |",
    "| Meetings held | $held |",
    "| Open pool (not yet sent) | $open |",
    "| Send pace per day | $([Math]::Round($pace, 2)) ($paceNote) |",
    "| Open pool contacted by | $poolDone (from $paceNote pace) |",
    "| Sent-to-held rate | $(if ($null -ne $rate) { [Math]::Round($rate, 3) } else { '-' }) ($rateNote) |",
    "| Projected meetings held by $($Deadline.ToString('yyyy-MM-dd')) | $(if ($null -ne $projected) { "$projected (pace $paceNote; rate $rateNote)" } else { '-' }) |",
    "| Lane meeting target | $($settings.meeting_target) |")
$lines += @('', '| Hook arm | Reached | Any reply | Not-positive replies | Meetings booked | WhatsApp blocks/reports | Email blocks/reports |', '|---|---|---|---|---|---|---|')
foreach ($a in $arms.Keys) {
    $r = $arms[$a]
    $lines += "| $a | $($r.Reached) | $($r.Replied) | $($r.NotPositive) | $($r.Booked) | $($r.WhatsAppIncidents) | $($r.EmailIncidents) |"
}
$counts = ($arms.Keys | ForEach-Object { "$_ $($arms[$_].Reached)" }) -join ', '
$lines += @('', $(if (-not @($arms.Values | Where-Object Reached -LT 800).Count) { 'Read-out point reached: every arm has reached 800 companies.' } else { "Directional: no winner until every arm reaches 800 companies ($counts)." }))

# Renewal figures (R10): only when the lane sets an InMail allowance and its subscription window.
$renewal = $null
if ($settings.inmail_allowance) {
    if ($settings.subscription_window -notmatch '^(\d{4}-\d{2}-\d{2})\.\.(\d{4}-\d{2}-\d{2})$') { throw "Setting 'subscription_window' must be 'YYYY-MM-DD..YYYY-MM-DD'." }
    $from = $Matches[1]; $until = $Matches[2]
    $inWindow = { param($t) $d = "$t".Substring(0, [Math]::Min(10, "$t".Length)); $d -ge $from -and $d -le $until }
    $sendsCsv = Join-Path $LaneDir 'sends-linkedin.csv'
    $sends = if (Test-Path -LiteralPath $sendsCsv) { @(Import-Csv -LiteralPath $sendsCsv) } else { @() }
    $credits = @($sends | Where-Object { (Split-Path $_.file -Leaf) -like 'linkedin-inmail-*' } |
        Group-Object { "$($_.key)|$(Split-Path $_.file -Leaf)" } |
        Where-Object { $_.Group[-1].result -eq 'sent' -and (& $inWindow $_.Group[-1].time) }).Count
    $replies = @($log | Where-Object { $_.to -eq 'replied' -and $_.reason -eq 'linkedin' -and (& $inWindow $_.time) } | ForEach-Object key | Select-Object -Unique).Count
    $meetings = @($log | Where-Object { $_.to -in 'meeting-booked', 'meeting-held' -and (& $inWindow $_.time) } | ForEach-Object key | Select-Object -Unique).Count
    $renewal = [pscustomobject]@{ Credits = $credits; Allowance = [int]$settings.inmail_allowance; Replies = $replies; Meetings = $meetings }
    $lines += @('', "InMail credits used: $credits of $($renewal.Allowance) ($from to $until). LinkedIn replies: $replies. Meetings: $meetings.")
}
Set-Content (Join-Path $LaneDir 'control-log.md') -Encoding utf8 -Value $lines
[pscustomobject]@{ Arms = $arms; Renewal = $renewal; Ever = $ever; Positive = $positive.Count; Booked = $booked; Held = $held; Open = $open; Pace = $pace; PaceNote = $paceNote; Rate = $rate; RateNote = $rateNote; Projected = $projected; PoolDone = $poolDone; Target = $settings.meeting_target }
