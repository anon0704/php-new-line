---
name: run-php-new-line
description: Run, test and audit the PHP Outreach Engine (php-new-line). Use to run the tests, check this machine's setup, run the docs-coverage and deploy-readiness audit, or confirm a newcomer or agent can set the engine up from the docs alone.
---

# Run php-new-line

PowerShell 7 repo with no server or GUI. Skills (`.claude/skills/`) are run by Claude Code itself; the code is `scripts/` (PowerShell modules) and `tests/` (standalone scripts, exit 1 on failure). All paths are relative to the repo root. The business data is in the workspace at `$env:WORKSPACE_DIR` (Google Drive), never in git.

## Prerequisites
`pwsh` 7+, `git`. Env vars from `docs/setup.md` step 1 (`WORKSPACE_DIR`, `BRAND_DIR`, `SENDER_*`) in `~/.claude/settings.json`. Python is not needed. Docker is needed only for the WhatsApp gateway.

## Agent path: audit
```bash
pwsh -NoProfile -File .claude/skills/run-php-new-line/audit.ps1 -RunTests
```
Read-only. Prints `PASS`/`GAP` lines and exits 1 on any gap. Checks: env and workspace folders, relative markdown links, every script named in a doc or skill, README table vs each SKILL.md version, stale prerequisites, test and CI instructions. Drop `-RunTests` for about 2 seconds instead of about 2 minutes.

## Tests
```bash
for t in tests/*.tests.ps1; do pwsh -NoProfile -File "$t" | tail -1; done
```
one script per module (17 at last count), about 2 minutes, `send-queue` alone takes about 1 minute. They use invented data in temp folders and fake SMTP, so nothing is sent. No Pester: each prints `All checks passed.`

## Machine readiness (sends nothing)
```bash
pwsh -NoProfile -File scripts/outreach-send/Test-SendSetup.ps1
```
Reports `ready` per channel and lane. "scheduled tasks not registered" means `Register-SendTasks.ps1` has not been run.

## Drive a script against real lane data safely
`Show-ControlLog.ps1` writes into the lane folder, so run it on a copy:
```bash
T="$TEMP/audit/lane"; mkdir -p "$T"; cp "$WORKSPACE_DIR/lanes/job-portals/"{lane.md,prospects.csv,prospect-log.csv} "$T/"
pwsh -NoProfile -File scripts/prospect-engine/Show-ControlLog.ps1 -LaneDir "$(cygpath -w "$T")" -Deadline 2026-12-31
```

## Gotchas
- `git ls-files 'a', 'b'` with two pathspecs in one PowerShell call returned nothing; use one call per pathspec.
- Show-ControlLog needs a `deadline` in `lane.md` or `-Deadline`.
- `Split-Path` of a root file returns empty; default to `.` before `Join-Path`.
- Never run the skills' send paths (`Invoke-DueSends`, `outreach-send`) to test; they contact real people.
