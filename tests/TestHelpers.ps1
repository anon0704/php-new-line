# Minimal assertions shared by the prospect-engine test scripts. A failed
# check is counted, and the script exits 1 at the end if any failed.

# Fake sender settings, so no test can reach a real mail server even if ~/.claude/settings.json holds real ones.
$env:SENDER_SMTP_HOST = 'invalid.test'; $env:SENDER_IMAP_HOST = 'invalid.test'; $env:SENDER_SMTP_PORT = '465'
$env:SENDER_SMTP_USER = 'test@invalid.test'; $env:SENDER_SMTP_PASSWORD = 'not-a-password'; $env:SENDER_SENT_FOLDER = 'Test'
$env:SECRETS_FILE = Join-Path ([IO.Path]::GetTempPath()) 'no-secrets-in-tests.json'   # no test reads the machine's real secrets

$script:Failures = 0

function Assert-True([bool]$Condition, [string]$Message) {
    if ($Condition) { Write-Host "  ok   $Message" } else { Write-Host "  FAIL $Message"; $script:Failures++ }
}

function Assert-Equal($Expected, $Actual, [string]$Message) {
    Assert-True ($Expected -eq $Actual) "$Message (expected '$Expected', got '$Actual')"
}

function Assert-Throws([scriptblock]$Block, [string]$Message) {
    $threw = $false
    try { & $Block } catch { $threw = $true }
    Assert-True $threw $Message
}

function New-TestLane {
    $dir = Join-Path ([IO.Path]::GetTempPath()) ("prospect-test-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $dir | Out-Null
    $dir
}

function New-VisitRules([string]$Ws) {
    # The two rule files the reply desk reads, with holidays for this year and the next two.
    New-Item -ItemType Directory "$Ws/rules" -Force | Out-Null
    $y = [datetime]::UtcNow.Year
    Set-Content "$Ws/rules/sales-plan.md" "### Visit times`n`nvisit_start: 09:00-17:30`nvisit_offer: 10:00, 15:00`nvisit_notice_days: 2`nvisit_gap_hours: 2`npublic_holidays: 2026-11-18, $y-12-25, $($y + 1)-01-01, $($y + 2)-01-01`nvisit_subject: Test visit, 30 minutes"
    Set-Content "$Ws/rules/messaging.md" "## Replying`n`n### What a reply may answer`n`n- **Price:** no figure.`n`n## Next section`n`nText."
}

function Approve-TestItems([string]$Lane, $Items) {
    # Writes an approved approvals.csv row for each queue item's file (every message of a WhatsApp), as the chain's yes does.
    Import-Module (Join-Path $PSScriptRoot '..\scripts\chain\Chain.psm1') -DisableNameChecking
    Import-Module (Join-Path $PSScriptRoot '..\scripts\outreach-send\Send-WhatsApp.psm1') -DisableNameChecking
    Start-ChainRun -LaneDir $Lane -RunId test
    foreach ($i in @($Items)) {
        $file = Join-Path $Lane "prospects/$($i.folder)/$($i.file)"
        $files = if ($i.channel -eq 'whatsapp') { Get-WhatsAppMessages $file } else { @($file) }
        foreach ($f in $files) { Add-Approval -LaneDir $Lane -ItemPath $f -Decision approved }
    }
}

function Set-TestHookArm([string]$Lane, [hashtable]$Arms) {
    # Fixtures only: writes arms straight into the register file; in the engine, Set-HookArm.ps1 is the only writer.
    $csv = Join-Path $Lane 'prospects.csv'; $rows = @(Import-Csv $csv)
    foreach ($r in $rows) { if ($Arms.ContainsKey($r.key)) { $r.hook_arm = $Arms[$r.key] } }
    $rows | Export-Csv $csv -NoTypeInformation -Encoding utf8
}

function Add-TestCompany([string]$Lane, [hashtable]$Company) {
    # Add-Company, then the fixture's hook_arm (if any) through Set-TestHookArm.
    $c = $Company.Clone(); $arm = $c.hook_arm; $c.Remove('hook_arm'); Add-Company $Lane $c
    if ($arm) { Set-TestHookArm $Lane @{ $c.key = $arm } }
}

function Set-TestDailyCap([int]$N, [int]$Rolling30 = 900) {
    # Sets the daily cap and 30-day limit in every loaded copy of SendLog; checks written for 27 a day keep it.
    foreach ($m in @(Get-Module | ForEach-Object { if ($_.ModuleType -eq 'Script') { & $_ { (Get-Command Get-DailyCap -ErrorAction SilentlyContinue).Module } } }) + @(Get-Module SendLog)) {
        if ($m) { & $m { param($v, $r) $script:DailyCap = $v; $script:Rolling30Limit = $r } $N $Rolling30 }
    }
}

function Complete-Test {
    if ($script:Failures) { Write-Host "$script:Failures check(s) failed."; exit 1 }
    Write-Host 'All checks passed.'
}
