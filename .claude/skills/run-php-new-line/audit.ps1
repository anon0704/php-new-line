# Read-only docs-coverage and deploy-readiness audit for php-new-line. Run from the repo root:
#   pwsh -NoProfile -File .claude/skills/run-php-new-line/audit.ps1 [-RunTests]
# Prints PASS/GAP lines; exits 1 if any GAP. Writes nothing to the repo or the workspace.
param([switch]$RunTests)
$ErrorActionPreference = 'Stop'
$root = (git rev-parse --show-toplevel).Trim()
Set-Location $root
$gaps = 0
function Pass($m) { Write-Host "PASS $m" }
function Gap($m) { Write-Host "GAP  $m"; $script:gaps++ }

# Docs that tell a newcomer how things are (research/plans/ideation are history, not guidance).
$docs = @('README.md', 'AGENTS.md', 'STRATEGY.md') + (git ls-files 'docs/*.md' | Where-Object { $_ -notmatch '^docs/(research|plans|ideation)/' }) + (git ls-files '.claude/skills/*/SKILL.md') + (git ls-files '.claude/skills/*/references/*.md')
$docText = ($docs | ForEach-Object { Get-Content $_ -Raw }) -join "`n"

# 1. Environment named in setup.md is present (names only, never values).
foreach ($v in 'WORKSPACE_DIR', 'BRAND_DIR', 'SENDER_NAME', 'SENDER_TITLE', 'SENDER_EMAIL', 'SENDER_MOBILE') {
    if (Get-Item "env:$v" -ErrorAction SilentlyContinue) { Pass "env $v set" } else { Gap "env $v not set (docs/setup.md step 1)" }
}
if ($env:WORKSPACE_DIR) {
    foreach ($d in 'rules', 'lanes', 'collateral', 'evidence') { if (-not (Test-Path (Join-Path $env:WORKSPACE_DIR $d))) { Gap "workspace folder $d missing" } }
    foreach ($f in 'business-model', 'sales-plan', 'messaging') { if (-not (Test-Path (Join-Path $env:WORKSPACE_DIR "rules/$f.md"))) { Gap "rules/$f.md missing" } }
}

# 2. Relative markdown links resolve.
foreach ($f in $docs) {
    $dir = Split-Path $f; if (-not $dir) { $dir = "." }
    foreach ($m in [regex]::Matches((Get-Content $f -Raw), '\]\((?!https?:|#|mailto:)([^)\s#]+)')) {
        if (-not (Test-Path (Join-Path $dir $m.Groups[1].Value))) { Gap "$f links to missing $($m.Groups[1].Value)" }
    }
}

# 3. Every script and module is named in some guidance doc.
foreach ($s in git ls-files 'scripts/*') {
    $name = [IO.Path]::GetFileNameWithoutExtension($s)
    if ($docText -notmatch ('\b' + [regex]::Escape($name) + '\b')) { Gap "$s is not named in any README/docs/SKILL" }
}

# 4. Every skill is in the README table, and its component version matches.
foreach ($sk in git ls-files '.claude/skills/*/SKILL.md') {
    $n = (Split-Path (Split-Path $sk) -Leaf); if ($n -like "run-*") { continue }
    $desc = (Get-Content $sk -Raw)
    $ver = [regex]::Match($desc, 'version (\d+)').Groups[1].Value
    $row = (Get-Content README.md | Where-Object { $_ -match "skills/$n/" }) -join ''
    if (-not $row) { Gap "README table has no row for skill $n"; continue }
    $rv = [regex]::Match($row, 'Version (\d+)').Groups[1].Value
    if ($ver -and $rv -and $ver -ne $rv) { Gap "README says $n Version $rv but SKILL.md says version $ver" } else { Pass "README row for $n matches" }
}
if ((Get-Content README.md -Raw) -match 'not decided|Deferred' -and (Test-Path .claude/skills/chain-run/SKILL.md)) { Gap 'README still lists component 5 as undecided/deferred but the chain-run skill exists' }

# 5. Stale prerequisites and phantom files.
if ((Get-Content docs/setup.md -Raw) -match 'Python 3') { Gap 'docs/setup.md requires Python, but no script uses it (PowerShell 7 is the real prerequisite)' }
if (Select-String -Path docs/data-boundary.md -Pattern 'config/example.env' -Quiet) { if (-not (Test-Path config/example.env)) { Gap 'docs/data-boundary.md cites config/example.env, which does not exist' } }
if ((Select-String -Path AGENTS.md -Pattern 'Test command:\*\* none' -Quiet) -and (Test-Path tests)) { Gap "AGENTS.md says 'Test command: none' but tests/ has $((Get-ChildItem tests -Filter *.tests.ps1).Count) scripts" }
if (-not (Select-String -Path README.md, docs/setup.md -Pattern 'tests/' -Quiet)) { Gap 'no doc tells a newcomer how to run tests/*.tests.ps1' }
if (-not (Select-String -Path README.md, docs/setup.md -Pattern 'Invoke-LocalCI' -Quiet)) { Gap 'README/setup never name the local CI gate' }
if (-not (Select-String -Path README.md, docs/setup.md -Pattern 'Test-SendSetup' -Quiet)) { Gap 'setup never names Test-SendSetup' }

# 6. Optional: run every test script.
if ($RunTests) {
    foreach ($t in Get-ChildItem tests -Filter *.tests.ps1) {
        $null = pwsh -NoProfile -File $t.FullName 2>&1
        if ($LASTEXITCODE -eq 0) { Pass "test $($t.Name)" } else { Gap "test $($t.Name) failed (exit $LASTEXITCODE)" }
    }
}
Write-Host "`n$gaps gap(s)."
exit ([int]($gaps -gt 0))
