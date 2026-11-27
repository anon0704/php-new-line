---
title: Call tracker for both lanes
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
date: 2026-11-10
---

# Call tracker for both lanes

## Goal Capsule

- **Objective:** the owner works through every callable prospect in both lanes from one readable list and records each call there, and her call outcomes reach lane progress without retelling them.
- **Means:** one CSV in the workspace, refreshed by a script that adds new callable prospects and keeps everything she has typed.
- **Product authority:** the owner (brainstorm, 2026-11-10).
- **Open blockers:** none.

## Product Contract

### Summary

A script builds `call-tracker.csv` in the workspace root from both lanes. Each row is one prospect with a first-call script and a number. The owner records each call with an outcome code, a note and a call-back date. Each refresh adds new rows, never touches her entries, and copies each new entry into the lane's call log through the existing `Start-Send` / `Complete-Send` route.

### Requirements

- **R1.** One CSV covering both lanes, human readable in Excel, hundreds of rows.
- **R2.** Columns, in order: `caller`, `lane`, `company`, `number`, `folder` (full absolute path to the prospect folder), `script` (full absolute path to its `text-pack.md`), `status`, then her columns `outcome`, `note`, `callback`, then `called_at` and `logged` (filled by the script).
- **R3.** A row appears for every prospect whose `text-pack.md` has a first-call script with a number, except those whose status is `replied`, `meeting-booked`, `meeting-held`, `closed` or `not-qualified`.
- **R4.** Rows sort as R12 says, then by `status` (`sent` first, then `approved`), lane and company.
- **R5.** `outcome` takes one of: `no-answer`, `voicemail`, `gatekeeper`, `spoke`, `callback`, `meeting`, `not-interested`, `wrong-number`, `dnc`. Anything else is reported on refresh and left unlogged.
- **R6.** A refresh keeps every value she typed, matched by lane and prospect key; it adds new rows and updates `number`, `status` and paths on existing ones.
- **R7.** A refresh stamps `called_at` on a newly filled outcome and logs it once to that lane's call log, then sets `logged` to the outcome logged. `meeting` also sets the prospect to `meeting-booked`; `dnc` closes it.
- **R8.** Every fill and refresh, the first backlog fill included, is done 100% by one script, with no agent reasoning and no model tokens. The chain run calls it as a plain script step after its last pack is written. She can also run it herself with one command. No scheduled task, and no new agent or session.
- **R12.** Several callers: `callers.txt` names them; each gets `call-sheet-<name>.csv`; a row keeps its caller; new rows go to the caller with fewest open rows; `call-tracker.csv` is then a read-only overview with a `caller` column; a sheet for a caller no longer listed stops the refresh. Rows sort call-backs first, then not yet called, finished calls last.
- **R11.** The first backlog fill is the same script run once; an agent may only start it and report its summary line.
- **R9.** If the CSV is open and locked, the refresh writes nothing, says so, and changes no lane log.
- **R10.** A second outcome on the same prospect (a call-back) is recorded by overwriting `outcome` and `note`; the previous call stays in the lane's call log.

### Acceptance Examples

- She types `voicemail` on row 12 and saves. Next refresh: `called_at` is filled, `logged` is `voicemail`, and the lane's call log has one call line for that prospect.
- A chain run makes 10 new packs. The refresh adds 10 rows; her notes on earlier rows are unchanged.
- She types `meeting`. The refresh logs the call and records "meeting booked" for that prospect, so lane status counts it.

### Scope Boundaries

- No dialler, no call recording, no Excel macros or formatting beyond plain CSV.
- The tracker is the owner's file; lane CSVs are still written only by the agent, through the existing scripts.

### Key Decisions

- **Outcome code + note** over free text, so outcomes can be counted and flow into lane progress (owner's choice).
- **Refresh after chain run and on her command** over a scheduled task (owner's choice).
- **Script only, no agent work:** keeps her quota for selling, not list upkeep (owner's choice).

## Planning Contract

### Key Technical Decisions

- **KTD1.** One script, `scripts/calls/Update-CallTracker.ps1 [-WorkspaceDir]` (default `$env:WORKSPACE_DIR`), plus `CallTracker.psm1` for testable functions. It reuses `Read-Register`, `Get-ProspectSlug` and `Set-ProspectStatus` (Register) and `Start-Send` / `Complete-Send` (SendLog) and writes no lane CSV itself.
- **KTD2.** Speed on Google Drive: a cache `call-tracker.cache.csv` in the workspace root holds each `text-pack.md` path, its last-write time and the number it parsed. A file is read again only when its time changes, so after the first fill a refresh reads only file times.
- **KTD3.** Number: the first Singapore number (`(\+65 ?)?[3689]\d{3} ?\d{4}`) in the 1,500 characters after the `First-call script` heading, written as `+65 XXXX XXXX`. A pack without one has no row.
- **KTD4.** Seeding: when a prospect has no tracker row yet and its lane `sends-call.csv` has a `sent` call, the row is filled from the latest call: `outcome` = the code before any `:`, `note` = the text after it, `called_at` = its time, `logged` = the code. Today's 10 calls appear already filled.
- **KTD5.** Logging a newly typed outcome: `Start-Send -Channel call` then `Complete-Send -Result sent -Message "<outcome>: <note>" -Actor owner`. `meeting` also calls `Set-ProspectStatus -To meeting-booked -Actor owner`; `dnc` calls `-To closed -Reason dnc`. A refused status move is reported and the call stays logged.
- **KTD6.** The locked-file check (R9) opens the CSV for write before any lane change; on failure it prints one line and exits 1.
- **KTD7.** Chain run: one line in `chain-run` step 6 runs the script. No other skill changes.

## Implementation Units

- **U1. CallTracker module and script.** Files: `scripts/calls/CallTracker.psm1`, `scripts/calls/Update-CallTracker.ps1`. Covers R1–R7, R9–R12. Verification: `tests/call-tracker.tests.ps1` on a temp lane fixture: a new pack adds a row; a typed outcome is kept on refresh, logged once and marked; `meeting` books the meeting; a bad code is reported and not logged; a locked file changes nothing; an existing call log seeds the row.
- **U2. Chain run hook and docs.** Files: `.claude/skills/chain-run/SKILL.md` (step 6, one line), `docs/setup.md` (one paragraph: how callers use it). Covers R8. Verification: read the diff; word count holds or falls apart from the added line.
- **U3. Backlog fill.** Run the script once against the live workspace; report its summary line. Covers R11. No repo change.

## Verification Contract

- `pwsh -NoProfile -File tests/call-tracker.tests.ps1` passes.
- Local CI (`Invoke-LocalCI.ps1`) passes.
- Backlog run prints row count per lane and shows the 10 logged calls with `logged` set.
