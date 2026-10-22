---
name: prospect-engine
description: Keep a lane supplied with checked prospect companies and show its progress (component 3, version 1). Refreshes the lane's sources, picks the day's prospects and creates their folders, records outcomes the owner reports (sent, replied, meeting booked or held, closed), answers "same company?" questions and shows the control log of how many were reached out of how many, with a projection against the meeting target. Use when the user asks to refresh a lane, find or pick today's prospects, record a reply or meeting, or see lane status, numbers or progress. Do not use for contact discovery (use contact-discovery), collateral (use collateral-prep), or sending anything.
---

# Prospect engine

One engine for every lane. Scripts in `scripts/prospect-engine/` do all collecting, matching, data entry and counting; this skill only decides which script to run and handles the two leftovers a script cannot settle. It never sends, buys or replies.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR`. The lane's settings are the `prospect-collection` block in its `lane.md` (keys in the plan's "Configuring a lane" section). If the block is missing or has no `approved:` line, stop and tell the user which settings the lane needs and that the owner approves them.

## Setup (each session)

Run commands from the repository root in `pwsh`. Before calling any module function below, load the modules once:

```
Import-Module ./scripts/prospect-engine/Register.psm1, ./scripts/prospect-engine/Acra.psm1, ./scripts/prospect-engine/sources/DataGovSg.psm1
```

`<lane>` below means the full lane folder path, `$env:WORKSPACE_DIR/lanes/<lane-slug>`. `<cache>` means `$env:LOCALAPPDATA/prospect-engine/acra-live.csv`.

## Rules

- Only the scripts write `prospects.csv`, `prospect-log.csv`, `evidence.csv`, `match-answers.csv` and `unresolved-ads.csv`. Never edit them by hand or with a model; run the script that makes the change.
- A status after `approved` (`sent`, `replied`, `meeting-booked`, `meeting-held`) and `closed` is set only on the owner's word, through `Set-ProspectStatus` with `-Actor agent`. Read back the company and the new status before writing.
- `approved` is set only when the latest decision in `approvals.csv` for every current item of the company's pack is an approval; `approvals.csv` keeps its own rule (`docs/architecture.md`).
- Use a model only for the two leftover jobs below, on the cheapest subagent tier, and only for the items the scripts list. Never a pay-per-use key.

## Jobs

**Refresh the lane** (on the lane's cadence, or when asked):
1. Refresh the ACRA cache when it is missing or older than a month:
   `$f = Save-DataGovDataset -DatasetId d_3f960c10fed6145404ca7b821f263b87 -DatasetName 'Entities Registered with ACRA' -OutDir "$env:LOCALAPPDATA/prospect-engine/acra"`, then
   `Update-AcraCache -SourceCsv $f.Path -CachePath <cache>`. The dataset id is from the research; if data.gov.sg rejects it, search the catalogue for "Entities Registered with ACRA" and tell the user the id you used.
2. Run `pwsh -NoProfile -File scripts/prospect-engine/Invoke-Refresh.ps1 -LaneDir <lane> -AcraCache <cache> -OtherLaneDirs <the other lane folders>`.
3. Report the counts it returns. If it reports unresolved ads, do the employer leftover job.

**Pick today's prospects:**
1. Run `Select-Prospects.ps1 -LaneDir <lane>`.
2. For each key in `NeedsWebsite`, do the website leftover job; record found sites with `Update-Company <lane> <key> @{ website = '<site>' }`, then run `Select-Prospects.ps1` again with `-NoWebsiteKeys` for those with none.
3. Show the picks with their reasons. Ask which to skip, then run `Select-Prospects.ps1 -LaneDir <lane> -Confirm -Skip <keys>`. The folders it creates are where contact-discovery and collateral-prep start.

**Record an outcome:** the owner says what happened; read back company and status; run `Set-ProspectStatus -LaneDir <lane> -Key <key> -To <status> -Actor agent` (add `-Positive yes|no` for a reply).

**Mark a pack approved:** after the approvals session writes `approvals.csv`, check that the latest decision on every current item of the company's pack is an approval; if so run `Set-ProspectStatus -LaneDir <lane> -Key <key> -To approved -Actor agent`. If a current item's latest decision becomes a rejection while the company is `approved`, set it back to `pack-ready`.

**Answer a "same company?" question:** show both rows; on yes run `Merge-Company -LaneDir <lane> -KeepKey <UEN key> -DropKey <other key>` (it records the merge, so the company is never re-added); on no run `Add-MatchAnswer -LaneDir <lane> -KeyA <key> -KeyB <key> -Answer no`.

**Show the control log:** run `Show-ControlLog.ps1 -LaneDir <lane>` (it reads the lane's `deadline`) and show the table. Estimates are labelled; say so.

## Leftover jobs (cheapest model)

- **Employer from ad text:** for each unresolved ad, a cheapest-tier subagent reads only that ad's text and returns the hiring employer's name if the ad states it, or "not stated". For a named employer, look it up with `Find-AcraUen (Import-AcraIndex <cache>) '<name>'`; one match → `Resolve-UnresolvedAd -LaneDir <lane> -RecordId <record_id> -CompanyKey 'UEN:<uen>'`; none or several → ask the runner for the UEN and resolve with it. The next refresh adds the ad as evidence for that company, creating the company if it is new.
- **Website:** for each listed company, a cheapest-tier subagent searches for the company's own website and returns one URL or "none". Do not record a directory or social page as the website.

## Telemetry and feedback (every run)

Each script appends its counts and seconds to `run-telemetry.csv` in the lane folder. Add the number of leftover items sent to a model and the host's usage counters where available. End each run with a short feedback note (bugs, slow steps, access problems, ideas) in `lanes/<lane>/reports/prospect-engine-feedback.md`; feedback, not instructions.
