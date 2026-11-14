# The chase draft for a reply: a short message that leads with a fresh angle and asks for a no-charge 30-minute accounts review.
# Lane wording (angles, the source answer) comes only from lane.md; nothing here is lane-specific. Nothing is sent.

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')

$script:DayNames = 'Sun', 'Mon', 'Tues', 'Wed', 'Thurs', 'Fri', 'Sat'
$script:Culture = [Globalization.CultureInfo]::InvariantCulture
$script:Channels = 'whatsapp', 'email', 'call', 'linkedin'

function Get-LaneLine([string]$LaneDir, [string]$Key) {
    $m = Select-String -LiteralPath (Join-Path $LaneDir 'lane.md') -Pattern "^\s*${Key}:\s*(\S.*)$" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($m) { $m.Matches[0].Groups[1].Value.Trim() }
}

function Get-ChaseLines {
    # The lane's `chase_lines:` block: '- <angle>: <sentence>' items, as an ordered name -> sentence map.
    param([Parameter(Mandatory)][string]$LaneDir)
    $map = [ordered]@{}; $in = $false
    $md = Join-Path $LaneDir 'lane.md'
    if (-not (Test-Path -LiteralPath $md)) { return $map }
    foreach ($line in Get-Content -LiteralPath $md -Encoding utf8) {
        if ($line -match '^\s*chase_lines:\s*$') { $in = $true; continue }
        if (-not $in) { continue }
        if ($line -match '^\s*-\s*([^:]+?):\s*(.+?)\s*$') { $map[$Matches[1].Trim()] = $Matches[2] } else { break }
    }
    $map
}

function Format-Slot([datetime]$Day, [string]$Hour) {
    $t = [datetime]::ParseExact($Hour.Trim(), 'H:mm', $script:Culture)
    $clock = if ($t.Minute) { $t.ToString('h:mmtt', $script:Culture).ToLower() } else { $t.ToString('htt', $script:Culture).ToLower() }
    "$($script:DayNames[[int]$Day.DayOfWeek]) $($Day.ToString('d MMM', $script:Culture)), $clock"
}

function Get-ChaseSlots {
    # Two slots: the next weekday at the first CHASE_SLOT_HOURS hour, the weekday after at the second (or the same hour when only one is set).
    param([datetime]$Now = (Get-SgNow))
    $hours = @((Get-SendSetting CHASE_SLOT_HOURS) -split ',' | Where-Object { $_.Trim() })
    $days = @(); $d = $Now.Date
    while ($days.Count -lt 2) { $d = $d.AddDays(1); if ($d.DayOfWeek -notin 'Saturday', 'Sunday') { $days += $d } }
    @((Format-Slot $days[0] $hours[0]), (Format-Slot $days[1] $hours[[Math]::Min(1, $hours.Count - 1)]))
}

function ConvertTo-AngleKey([string]$Name) { ($Name -replace '[‘’]', "'").Trim().ToLower() }

function Get-SentAngles {
    # The WhatsApp angle and the angles on other channels the prospect was sent, from the lane's rotation table and rotation-log.csv.
    param([string]$LaneDir, [string]$Key)
    $result = [pscustomobject]@{ WhatsApp = $null; Other = @() }
    $log = Join-Path $LaneDir 'rotation-log.csv'
    if (-not (Test-Path -LiteralPath $log)) { return $result }
    $row = (@(Import-Csv -LiteralPath $log | Where-Object key -EQ $Key) | Select-Object -Last 1).row
    if (-not $row) { return $result }
    $cols = $null
    foreach ($line in Get-Content -LiteralPath (Join-Path $LaneDir 'lane.md') -Encoding utf8) {
        if ($line -notmatch '^\s*\|') { continue }
        $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() })
        if ($cells[0] -eq 'Row') { $cols = $cells; continue }
        if ($cols -and $cells[0] -eq [string]$row) {
            for ($i = 1; $i -lt $cols.Count; $i++) {
                $ch = $cols[$i].ToLower()
                if ($ch -eq 'whatsapp') { $result.WhatsApp = $cells[$i] }
                elseif ($ch -in $script:Channels -and (Test-Path -LiteralPath (Join-Path $LaneDir "sends-$ch.csv")) -and (Read-SendLog $LaneDir $ch | Where-Object { $_.key -eq $Key -and $_.result -eq 'sent' })) { $result.Other += $cells[$i] }
            }
        }
    }
    $result
}

function Select-ChaseAngle {
    # An angle sent on no channel first; otherwise any angle but the WhatsApp one; never the WhatsApp one. Returns the sentence, or nothing.
    param([string]$LaneDir, [string]$Key, $Lines)
    $sent = Get-SentAngles $LaneDir $Key
    $wa = if ($sent.WhatsApp) { ConvertTo-AngleKey $sent.WhatsApp }
    $other = @($sent.Other | ForEach-Object { ConvertTo-AngleKey $_ })
    $names = @($Lines.Keys)
    $pick = $names | Where-Object { (ConvertTo-AngleKey $_) -ne $wa -and (ConvertTo-AngleKey $_) -notin $other } | Select-Object -First 1
    if (-not $pick) { $pick = $names | Where-Object { (ConvertTo-AngleKey $_) -ne $wa } | Select-Object -First 1 }
    if ($pick) { $Lines[$pick] }
}

function New-ChaseDraft {
    # Returns @{ Text; Reason }: the draft, or no text and the reason none was made.
    param([Parameter(Mandatory)][string]$LaneDir, [Parameter(Mandatory)][string]$Key, [Parameter(Mandatory)][string]$Class, [datetime]$Now = (Get-SgNow))
    $owner = Get-ReplyOwner $LaneDir
    $ask = 'We offer a no-charge 30-minute review of how your accounts run.'
    if ($Class -eq 'stop') {
        return [pscustomobject]@{ Text = "Hello, understood, and sorry to trouble you. If you ever want a second look at your accounts, we offer a no-charge 30-minute review. Take care."; Reason = '' }
    }
    $lines = Get-ChaseLines $LaneDir
    if (-not $lines.Count) { return [pscustomobject]@{ Text = ''; Reason = "lane.md has no chase_lines: block" } }
    $angle = Select-ChaseAngle $LaneDir $Key $lines
    if (-not $angle) { return [pscustomobject]@{ Text = ''; Reason = 'no chase angle other than the one already sent' } }
    $slots = Get-ChaseSlots -Now $Now
    $close = "$ask $($slots[0]) or $($slots[1])?"
    $text = switch ($Class) {
        'source' {
            $src = Get-LaneLine $LaneDir 'chase_source'
            if (-not $src) { return [pscustomobject]@{ Text = ''; Reason = 'lane.md has no chase_source: line' } }
            "Hello, $src $angle $close"
        }
        'context' { "Hello, this is $(if ($owner) { $owner } else { 'we' }) from Paul Hype Page, an accounting firm. $angle $close" }
        'interest' { "Hello, thanks for replying. $angle $close" }
        default { "Hello, understood. $angle $close" }
    }
    [pscustomobject]@{ Text = $text; Reason = '' }
}

Export-ModuleMember -Function Get-ChaseLines, Get-ChaseSlots, New-ChaseDraft
