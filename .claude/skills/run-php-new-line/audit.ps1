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

# 4. Every skill is in the README table.
foreach ($sk in git ls-files '.claude/skills/*/SKILL.md') {
    $n = (Split-Path (Split-Path $sk) -Leaf); if ($n -like "run-*") { continue }
    $row = (Get-Content README.md | Where-Object { $_ -match "skills/$n/" }) -join ''
    if (-not $row) { Gap "README table has no row for skill $n" } else { Pass "README row for $n" }
}

# 5. Every in-app scheduled task that works in this repo is in the docs, so no job lives only on this machine.
foreach ($t in Get-ChildItem (Join-Path $HOME '.claude/scheduled-tasks/*/SKILL.md') -ErrorAction SilentlyContinue | Where-Object { (Get-Content $_ -Raw) -match 'php-new-line' }) {
    if ($docText.Contains("``$($t.Directory.Name)``")) { Pass "in-app task $($t.Directory.Name) documented" } else { Gap "in-app task $($t.Directory.Name) is in no doc" }
}

# 6. Optional: run every test script.
if ($RunTests) {
    foreach ($t in Get-ChildItem tests -Filter *.tests.ps1) {
        $null = pwsh -NoProfile -File $t.FullName 2>&1
        if ($LASTEXITCODE -eq 0) { Pass "test $($t.Name)" } else { Gap "test $($t.Name) failed (exit $LASTEXITCODE)" }
    }
}
Write-Host "`n$gaps gap(s)."
exit ([int]($gaps -gt 0))
