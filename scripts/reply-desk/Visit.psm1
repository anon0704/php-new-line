# When a visit may be, which are agreed, and the message to the person who attends it. The hours, notice, gap and holidays are
# read from the workspace's rules/sales-plan.md, "Visit times"; none is set here.
$ErrorActionPreference = 'Stop'

Import-Module (Join-Path $PSScriptRoot '..\outreach-send\SendLog.psm1')
Import-Module (Join-Path $PSScriptRoot '..\prospect-engine\Register.psm1')
Import-Module (Join-Path $PSScriptRoot 'ReplyDrafts.psm1')

$script:En = [cultureinfo]::InvariantCulture
$script:Days = 'Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday'
$script:Months = 'January|February|March|April|May|June|July|August|September|October|November|December'

function Get-VisitRule([string]$WorkspaceDir) {
    $text = Get-Content -LiteralPath (Join-Path $WorkspaceDir 'rules/sales-plan.md') -Raw
    $v = @{}
    foreach ($k in 'visit_start', 'visit_offer', 'visit_notice_days', 'visit_gap_hours', 'public_holidays', 'visit_subject') {
        if ($text -notmatch "(?m)^${k}:[ \t]*(\S.*?)\s*$") { throw "rules/sales-plan.md has no $k line." }
        $v[$k] = @($Matches[1] -split '\s*,\s*')
    }
    $from, $to = $v.visit_start[0] -split '\s*-\s*' | ForEach-Object { [timespan]$_ }
    @{ From = $from; To = $to; Offer = @($v.visit_offer | ForEach-Object { [timespan]$_ }); Notice = [int]$v.visit_notice_days[0]; Gap = [double]$v.visit_gap_hours[0]; Holidays = $v.public_holidays; Subject = $v.visit_subject -join ', ' }
}

function Format-Visit([datetime]$At) { $At.ToString("dddd d MMMM 'at' h:mm", $script:En) + $At.ToString('tt', $script:En).ToLower() }

function ConvertFrom-VisitText([string]$Text, [datetime]$Now) {
    # The visits a message names, each written as Format-Visit writes it. Any other day, date or clock time is refused, so nothing unchecked reaches them.
    $seen = [Collections.Generic.List[datetime]]::new()
    $pattern = "\b($script:Days) (\d{1,2}) ($script:Months) at (\d{1,2}:\d{2}[ap]m)\b"
    foreach ($m in [regex]::Matches($Text, $pattern)) {
        $at = foreach ($y in $Now.Year, ($Now.Year + 1)) {
            $d = [datetime]::MinValue
            if ([datetime]::TryParseExact("$($m.Groups[2].Value) $($m.Groups[3].Value) $y $($m.Groups[4].Value)", 'd MMMM yyyy h:mmtt', $script:En, 'None', [ref]$d) -and $d.Date -ge $Now.Date) { $d; break }
        }
        if (-not $at -or "$($at.DayOfWeek)" -ne $m.Groups[1].Value) { throw "Not sent: '$($m.Value)' is not a real date. Copy a time from visit_slots." }
        if ($at -notin $seen) { $seen.Add($at) }
    }
    $rest = $Text -creplace $pattern
    if ($rest -match "(?i)\b($script:Days|tomorrow|tonight|noon|o'clock|(?-i:Mon|Tues?|Wed|Thu(rs?)?|Fri|Sat|Sun))\b|\b\d{1,2}([:.]\d{2})?\s?(am|pm)\b|\b\d{1,2}:\d{2}\b|\b\d{1,2}(st|nd|rd|th)?\s(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\b") { throw "Not sent: '$($Matches[0])'. Write a day or time only as a whole visit, like '$(Format-Visit $Now.Date.AddHours(10))', copied from visit_slots." }
    , @($seen | Sort-Object)
}

function Get-Visits([string]$WorkspaceDir) {
    # Every visit named in an answer that went (taught and told: it went, and the owner is changing it) or is going: one time holds, two are offered, and one is agreed only when it answers something new from them. The latest per company is what stands.
    foreach ($g in Get-AnsweredDraft $WorkspaceDir | Where-Object { $_.Visit -and ($_.Status -in 'ready', 'unknown', 'sent' -or ($_.Status -eq 'taught' -and $_.Told)) } | Group-Object Key) {
        $last = $g.Group[-1]   # by number: the owner's words on an older one give it a later time
        [pscustomobject]@{ Key = $g.Name; Company = $last.Company; Times = @($last.Visit -split ';' | ForEach-Object { [datetime]$_ }); Agreed = $last.Fresh -and $last.Visit -notmatch ';'
            Offered = @($g.Group.Visit -split ';' | ForEach-Object { [datetime]$_ }) }
    }
}

function Get-VisitFault($Rule, $Visits, [string]$Key, [datetime]$At, [datetime]$Now) {
    # Why this company cannot have that time, or nothing.
    $off = { param($d) $d.DayOfWeek -in 'Saturday', 'Sunday' -or $d.ToString('yyyy-MM-dd') -in $Rule.Holidays }
    if (-not ($Rule.Holidays -like "$($At.Year)-*")) { return "the public holidays of $($At.Year) are not in rules/sales-plan.md" }
    if (& $off $At) { return 'it is a weekend or a public holiday' }
    if ($At.TimeOfDay -lt $Rule.From -or $At.TimeOfDay -gt $Rule.To) { return 'it is outside visit hours' }
    if ($clash = $Visits | Where-Object { $_.Times.Count -eq 1 -and $_.Key -ne $Key -and [Math]::Abs(($_.Times[0] - $At).TotalHours) -lt $Rule.Gap }) { return "it is too close to the visit to $($clash[0].Company)" }
    if ($At.Date -le $Now.Date) { return 'it is too soon' }
    if ($At -in ($Visits | Where-Object Key -EQ $Key).Offered) { return }
    $free = 0; for ($d = $Now.Date.AddDays(1); $d -lt $At.Date; $d = $d.AddDays(1)) { if (-not (& $off $d)) { $free++ } }
    if ($free -lt $Rule.Notice) { 'it is too soon' }
}

function Get-VisitSlots([string]$WorkspaceDir, [string]$Key, [datetime]$Now) {
    # The next 20 free times to offer, as they must be written. A missing holiday year ends the list.
    $rule = Get-VisitRule $WorkspaceDir; $visits = @(Get-Visits $WorkspaceDir)
    @(foreach ($i in 1..30) { foreach ($t in $rule.Offer) { $at = $Now.Date.AddDays($i) + $t; if (-not (Get-VisitFault $rule $visits $Key $at $Now)) { Format-Visit $at } } }) | Select-Object -First 20
}

function Get-VisitHost([string]$LaneDir) {
    # Who attends the lane's visits, from its "visit_to: <mobile> <name>" line, and the WhatsApp account that asks them, from "visit_from:".
    # Calendar: the address an agreed visit is put in the calendar of, from "visit_calendar:".
    $text = "$(Get-Content -LiteralPath (Join-Path $LaneDir 'lane.md') -Raw)"
    $from = if ($text -match '(?m)^visit_from:[ \t]*(\S.*?)\s*$') { $Matches[1] }
    $calendar = if ($text -match '(?m)^visit_calendar:[ \t]*(\S+@\S+)\s*$') { $Matches[1] }
    if ($text -match '(?m)^visit_to:[ \t]*(\S+)[ \t]+(\S.*?)\s*$') { [pscustomobject]@{ Mobile = $Matches[1]; Name = $Matches[2]; From = $from; Calendar = $calendar } }
}

function Format-VisitNotice($Draft, [string]$Name, $Earlier) {
    # The message asking the person who attends whether they are free. $Earlier: the times they were last told for this company.
    $bold = { param($v) ($v -split ';' | ForEach-Object { "*$(Format-Visit ([datetime]$_))*" }) -join ' or ' }
    $source = Select-String -LiteralPath (Join-Path $Draft.LaneDir 'lane.md') -Pattern '^- Lead source:\s*(.+)$' | Select-Object -First 1
    $site = (Get-Company $Draft.LaneDir $Draft.Key).website -replace '^https?://(www\.)?|/$'
    @(
        "*Visit: $((Get-VisitRule (Split-Path (Split-Path $Draft.LaneDir))).Subject)*`n"
        "Hi $Name, are you free on $(& $bold $Draft.Visit)? $(if ($Draft.Visit -match ';') { 'We offered these and they have not picked yet.' } elseif ($Draft.Fresh) { 'They have agreed to this time.' } else { 'We asked them for this time and they have not answered yet.' })$(if ($Earlier) { " This replaces $((& $bold $Earlier) -replace '\*')." })`n"
        "Company: $($Draft.Company)"
        "Lane: $(if ($source) { $source.Matches[0].Groups[1].Value } else { $Draft.Lane })"
        if ($site) { "Website: $site" }
        "What they do: $($Draft.About)"
    ) -join "`n"
}

function Format-VisitInvite($Draft, $Who, [string]$From, [datetime]$Now) {
    # The visit as a calendar invitation (RFC 5545), marked when they have not agreed yet. One id per company, so a new time moves the entry instead of adding one.
    $utc = { param($t) ([datetime]$t).AddHours(-8).ToString("yyyyMMdd'T'HHmmss'Z'", $script:En) }
    $esc = { param($t) "$t" -replace '([\\;,])', '\$1' -replace '\r?\n', '\n' }
    $id = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes("$($Draft.Lane)|$($Draft.Key)"))).Substring(0, 24)
    $site = (Get-Company $Draft.LaneDir $Draft.Key).website -replace '^https?://(www\.)?|/$'
    $lines = 'BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//reply-desk//EN', 'METHOD:REQUEST', 'BEGIN:VEVENT', "UID:$id@$(($From -split '@')[-1])",
        "SEQUENCE:$([long][Math]::Floor([DateTimeOffset]::new($Now, [timespan]::FromHours(8)).ToUnixTimeSeconds() / 60))", "DTSTAMP:$(& $utc $Now)", "DTSTART:$(& $utc $Draft.Visit)", "DTEND:$(& $utc ([datetime]$Draft.Visit).AddMinutes(30))",
        "SUMMARY:$(& $esc "$(if (-not $Draft.Fresh) { 'Waiting for their yes. ' })Visit: $($Draft.Company), with $($Who.Name)")", "LOCATION:$(& $esc "$($Draft.Company)'s office (address: see the WhatsApp chat)")", "DESCRIPTION:$(& $esc (@($Draft.About; if ($site) { "Website: $site" }; "Reply desk: $(Get-DraftLabel $Draft)") -ne '' -join "`n"))",
        "ORGANIZER:mailto:$From", "ATTENDEE;PARTSTAT=NEEDS-ACTION;RSVP=TRUE:mailto:$($Who.Calendar)", "STATUS:$(if ($Draft.Fresh) { 'CONFIRMED' } else { 'TENTATIVE' })", 'END:VEVENT', 'END:VCALENDAR'
    (($lines | ForEach-Object { $_ -replace '(.{60})(?=.)', "`$1`r`n " }) -join "`r`n") + "`r`n"
}

Export-ModuleMember -Function Format-VisitInvite, Get-VisitRule, Format-Visit, ConvertFrom-VisitText, Get-Visits, Get-VisitFault, Get-VisitSlots, Get-VisitHost, Format-VisitNotice
