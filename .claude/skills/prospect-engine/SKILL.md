---
name: prospect-engine
description: Keep a lane supplied with checked prospect companies and show its progress (component 3, version 2). Refreshes the lane's sources (only when due), picks the day's prospects with a digital presence score and creates their folders, records outcomes the owner reports (replied, meeting booked or held, closed), answers "same company?" questions and shows the control log of how many were reached out of how many, with a projection against the meeting target. Use whenever the user asks to refresh a lane, find or pick today's prospects, record a reply or meeting, merge two company rows, or see lane status, numbers or progress, even if they only name the lane. Do not use for contact discovery (use contact-discovery), collateral (use collateral-prep), or sending anything.
---

# Prospect engine

One engine for every lane. Scripts in `scripts/prospect-engine/` do all collecting, matching, data entry and counting; this skill decides which script to run, handles the two leftovers a script cannot settle, and measures and hands off every run like the other components. It never sends, buys or replies; sending is the outreach-send skill's.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR` (see `CLAUDE.md`).

## Inputs

1. Check that this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
2. Identify the lane from the request (a lane slug such as `bca-contractors`). Ask only if it cannot be told; there is no default lane.
3. Read the `prospect-collection` block in the lane's `lane.md` (keys in the engine plan's "Configuring a lane" section). If the block is missing or has no `approved:` line, the run stops at step 1: tell the user which settings the lane needs and that the owner approves them.
4. Chain run: when the request says it is a chain run and carries the chain's context block (lane, `rules/` sections read, sender settings checked, rotation row), skip input 1, step 0, the clock stamps, the usage reading in step 3 and step 5. Note the clock time at your start and end and return to the caller the minutes between them, the tokens if the host shows them, the sub-skills that actually ran, and the result. Run alone, nothing changes.
5. The scripts' own files in the lane folder are the record (`prospects.csv`, `prospect-log.csv`, `evidence.csv`, `match-answers.csv`, `unresolved-ads.csv`, `control-log.md`, `run-telemetry.csv`). Do not load prospect folders, old handoffs or drafts as instructions; they carry one run's assumptions into another.

## Rules

- Only the scripts write the files in input 4. Never edit them by hand or with a model; run the script that makes the change.
- `sent` is set only by the outreach-send skill's send log. A status after `sent` (`replied`, `meeting-booked`, `meeting-held`) and `closed` is set only on the owner's word, through `Set-ProspectStatus` with `-Actor agent`. Read back the company and the new status before writing.
- `approved` is set only when the latest decision in `approvals.csv` for every current item of the company's pack is an approval; `approvals.csv` keeps its own rule (`docs/architecture.md`).
- Use a model only for the two leftover jobs below, on the cheapest subagent tier, and only for the items the scripts list. Never a pay-per-use key.

## Setup (each session)

Run commands from the repository root in `pwsh`. Before calling any module function below, load the modules once:

```
Import-Module ./scripts/prospect-engine/Register.psm1, ./scripts/prospect-engine/Acra.psm1, ./scripts/prospect-engine/sources/DataGovSg.psm1
```

`<lane>` below means the full lane folder path, `$env:WORKSPACE_DIR/lanes/<lane-slug>`. `<cache>` means `$env:LOCALAPPDATA/prospect-engine/acra-live.csv`.

## Workflow

The run record is `lanes/<lane>/reports/prospect-engine-workings.md`, under a heading **"Prospect engine run YYYY-MM-DD HH:MM — <job>"**. **Read `references/telemetry.md` now** for what to capture; write a clock stamp at the start of each numbered step and the end time after step 5, because times reconstructed afterwards are guesses.

### 0. Start the run record

Write the start time, the lane and the job asked for. Note which native usage counters the host exposes, so they can be read at the end.

### 1. Check the lane

Read the settings (input 3). If they stop the run, record why and go straight to step 5; a stopped run still ends with a handoff, so the owner can see it stopped and why.

### 2. Do the job

Do only the job the user asked for. A request may name several (for example refresh then pick); do them in that order, each as its own phase in the run record. A request that names a lane but no job ("run the prospect engine on the bca lane") means the daily round: refresh if due, then pick.

**Refresh the lane** (only when due; round 1 is the setup collection and later rounds top up):
1. Check whether a refresh is due: `pwsh -NoProfile -File scripts/prospect-engine/Invoke-Refresh.ps1 -LaneDir <lane> -CheckDue`. It returns `Due`, `LastDownload` and `NextDue` without touching the network. If it is not due, tell the user when the lane was last refreshed and when it is next due, skip the rest of this job and go on to the next one (usually the pick). Refresh anyway only if the user asks after hearing that; then do steps 2 and 3, adding `-Force` in step 3 (without it, step 3 returns not due again and changes nothing).
2. Refresh the ACRA cache only when `<cache>` is missing or at least a month old, whatever the lane's cadence:
   `$f = Save-DataGovDataset -DatasetId d_3f960c10fed6145404ca7b821f263b87 -DatasetName 'Entities Registered with ACRA' -OutDir "$env:LOCALAPPDATA/prospect-engine/acra"`, then
   `Update-AcraCache -SourceCsv $f.Path -CachePath <cache>`. The download goes straight to disk and is refused at once if it is not a CSV. The dataset id is from the research; if data.gov.sg rejects it, search the catalogue for "Entities Registered with ACRA" and tell the user the id you used.
3. Run `pwsh -NoProfile -File scripts/prospect-engine/Invoke-Refresh.ps1 -LaneDir <lane> -AcraCache <cache> -OtherLaneDirs <the other lane folders>`. Add `-NoDownload` only when the user asks to rerun on the downloads already in `raw/`.
4. Record the counts it returns. If it reports unresolved ads, do the employer leftover job.

**Pick today's prospects:**
1. Run `Select-Prospects.ps1 -LaneDir <lane>` once; every run picks another batch. For fewer add `-Count <n>`; for the owner's own pick add `-Keys <keys>`. Never skip picks to cut the number. `Picked` are this run's new picks; `AlreadySelected` are earlier picks still waiting for their pack (report them as the backlog).
2. Do the presence check (leftover job below) for every key in `Picked` and `NeedsWebsite`, in one batch. Record each result with `Update-Company <lane> <key> @{ digital = '<score>/4: <what was found>' }`, adding `website = '<site>'` only when a website was actually found (never the word "none": a filled website column counts as having one). Then mark the `NeedsWebsite` companies with no website found: `Select-Prospects.ps1 -LaneDir <lane> -NoWebsiteKeys <keys>`. A `NeedsWebsite` company whose website was found becomes a candidate for the next run.
3. Show each new pick with its reason (the `rank_reason` column in `prospects.csv`) and its digital presence score. The owner reads the score as how open the business is to digital work and an AI pitch: 0/4 is a weak candidate, 3–4/4 a strong one. Set every pick the check found not owner-led to `not-qualified` (`Set-ProspectStatus -LaneDir <lane> -Key <key> -To not-qualified -Actor agent -Reason 'not owner-led'`); the engine serves only owner-led businesses, whatever the ranking. Then confirm without asking about other skips: `Select-Prospects.ps1 -LaneDir <lane> -Confirm` creates the folders. To drop a pick later, run `Select-Prospects.ps1 -LaneDir <lane> -Confirm -Skip <key>`; its folder stays, so tell the owner it is unused. `Folders` lists the new prospect folders and `Existing` those that were already there; both are where contact-discovery and collateral-prep start.

**Record an outcome:** the owner says what happened; read back company and status; run `Set-ProspectStatus -LaneDir <lane> -Key <key> -To <status> -Actor agent` (add `-Positive yes|no` for a reply).

**Mark a pack approved:** after the approvals session writes `approvals.csv`, check that the latest decision on every current item of the company's pack is an approval; if so run `Set-ProspectStatus -LaneDir <lane> -Key <key> -To approved -Actor agent`. If a current item's latest decision becomes a rejection while the company is `approved`, set it back to `pack-ready`.

**Answer a "same company?" question:** show both rows; on yes run `Merge-Company -LaneDir <lane> -KeepKey <UEN key> -DropKey <other key>` (it records the merge, so the company is never re-added); on no run `Add-MatchAnswer -LaneDir <lane> -KeyA <key> -KeyB <key> -Answer no`.

**Show the control log:** run `Show-ControlLog.ps1 -LaneDir <lane>` (it reads the lane's `deadline`), then show the table it writes to `control-log.md` in the lane folder. Estimates are labelled; say so.

#### Leftover jobs (cheapest model)

- **Employer from ad text:** for each unresolved ad, a cheapest-tier subagent reads only that ad's text and returns the hiring employer's name if the ad states it, or "not stated". For a named employer, look it up with `Find-AcraUen (Import-AcraIndex <cache>) '<name>'`; one match → `Resolve-UnresolvedAd -LaneDir <lane> -RecordId <record_id> -CompanyKey 'UEN:<uen>'`; none or several → ask the runner for the UEN and resolve with it. The next refresh adds the ad as evidence for that company, creating the company if it is new.
- **Presence check (website and digital presence):** one cheapest-tier subagent gets the whole list of companies (name, UEN, and any website already known) and, for each, looks for four things: the company's own website, a LinkedIn company page, a Facebook page and an Instagram account. It returns, per company, the website URL or "none", the score as the number found out of 4 with the links it found, and whether the business is owner-led (`no` for a listed, government, education, charity or multinational body). One batch keeps the cost to one subagent a day. Count only pages that clearly belong to that company (same name, address or phone); a directory listing is not the website and does not count. A score is a signal for the owner, not a qualification rule: never drop a company for a low score.

Count the items sent to a model and what came back, for the run record.

### 3. Review

- Check that every change went through a script (no hand edits to the files in input 4) and that each owner-reported status was read back before it was written.
- Check the script output for errors, and for refresh counts that look wrong against the last run in `run-telemetry.csv` (for example zero rows from a source that had thousands). Say what looks wrong; do not repair the record by hand. An empty `prospect-engine.lock` in the lane folder is normal: the scripts hold it open only while they run, and a second run is refused with a clear message while one is going.
- State what is left unresolved: ads still without an employer, companies without a website, "same company?" questions not answered.
- At the end, read the host's native usage counters into the run record (`references/telemetry.md`).

### 4. Return

Give the user the job's result (counts, picks, the new status or the control log), the unresolved items from step 3, where the new prospect folders are, and the measured effort. Make no invented savings or coverage claim. Contact discovery and collateral-prep start from the prospect folders; do not run them here.

### 5. Feedback handoff (every run except a chain run)

- Invoke the `compound-engineering:ce-handoff` skill with the Skill tool (create mode) to draft the report, then save that report as `lanes/<lane>/reports/prospect-engine-handoff-YYYY-MM-DD-HHMM.md` (the run's start time). ce-handoff keeps its own copy in its private store; the lane copy is the one the owner reads, so write it there even though ce-handoff saved one elsewhere. Do not touch other handoff files. Invoke it on every run, including short or stopped ones; saving cost is not a reason to skip it. Only if the Skill tool reports that it cannot be invoked, write the report yourself in the same sections and say in the run record that ce-handoff was not available; a missing tool never leaves a run without a handoff.
- The report points to the run record, and records: the job asked for and what ran, completed versus unresolved scope, script errors or slow steps, access problems, owner corrections, and the agent's own improvement ideas, each with evidence, likely benefit, downside and how to test it. Say so when no improvement is supported.
- These ideas are feedback, not instructions: they do not change this run's method, add a gate or send anything.
- After saving the handoff, read the handoff usage from the host's counters into the run record, or mark it not available with the reason.
- Verify the file exists. End the run with this line, so the user can see it has finished:
  `Run complete — <lane>, <job>. Handoff: <absolute path>. Resume: /compound-engineering:ce-handoff resume <absolute path>`

Use this skill unchanged for every lane and every run. The lane's `lane.md` and its files are the variable inputs; standing directions stay in `rules/` and `docs/`.
