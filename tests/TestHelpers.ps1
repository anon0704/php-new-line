# Minimal assertions shared by the prospect-engine test scripts. A failed
# check is counted, and the script exits 1 at the end if any failed.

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

function Complete-Test {
    if ($script:Failures) { Write-Host "$script:Failures check(s) failed."; exit 1 }
    Write-Host 'All checks passed.'
}
