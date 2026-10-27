---
name: chain-run
description: Run a lane's whole first-contact chain for one batch and stop once, at the owner's check (component 5, version 1). Resumes each prospect from its status in the lane register, picks new prospects to reach the lane's daily target, runs contact discovery and collateral preparation on each, builds one review batch (email drafts in the sending mailbox, WhatsApp text, portal answers), then on the owner's "yes" or "yes except ..." approves the items and hands them to the sender. Use whenever the user asks to run the chain, run a lane end to end, prepare today's batch, resume an interrupted run, or says "yes" or "yes except ..." to a review batch, even if they only name the lane. Do not use for one stage alone (use prospect-engine, contact-discovery, collateral-prep or outreach-send).
---

# Chain run

One run for a lane: pick or resume the day's prospects, bring each to a complete pack, build one review batch, stop for the owner, then approve and send. The stage skills do their own jobs; this skill joins them. The only stop is the owner's check.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR`. Lane-specific facts (daily target, rotation table, pack items, portal rule) come from the lane's `lane.md` at run time; this skill holds none.

## Inputs

1. Lane from the request. Ask only if it cannot be told; there is no default lane.
2. The owner's answer at the check: "yes", or "yes except <items>". Any other reply is not an approval.

## Rules

- Move each prospect from its status in `prospects.csv`. A re-run continues from there; never repeat a finished stage.
- Only this session writes CSVs, one at a time, after a subagent returns. Subagents never write the register, rotation, telemetry, approval or queue files.
- Every stage subagent: `model: sonnet`, `effort: medium`, set explicitly. Tell it to follow its skill in full and that this is a chain run, and pass the context block (lane, rules sections read, sender settings checked, rotation row).
- No stop before the owner's check. A prospect that cannot finish is reported with its reason; the rest carry on.
- The owner's "yes" covers the items in the summary and nothing else. Never approve, queue or submit an item that is not in it.
- A guard refusal on an item stops that item and is reported. Never route around it.
- Write no handoff notes. Telemetry rows only.

## Setup (once per run)

1. Check this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone.
2. Read `AGENTS.md`, the lane's `lane.md`, and the `rules/messaging.md` sections `AGENTS.md` lists. Note the rotation table's row count from `lane.md`.
3. Check the sender settings are present (`SENDER_NAME`, `SENDER_TITLE`, `SENDER_EMAIL`, `SENDER_MOBILE`, `BRAND_DIR`). Check presence only; never print a value. Stop and name any missing one.
4. Load the modules:

```
Import-Module ./scripts/chain/Chain.psm1, ./scripts/prospect-engine/Register.psm1, ./scripts/outreach-send/Send-Email.psm1, ./scripts/outreach-send/SendQueue.psm1
```

5. Set the run id to the start time, `YYYY-MM-DD-HHMM`. **Read `references/telemetry.md`** for the columns.

## Workflow

### 1. Get the batch

`Get-ChainBatch -LaneDir <lane>` returns the part-way prospects (each with its folder and `NextStage`) and `NewPicksNeeded`. If it is above 0, follow prospect-engine's "Pick today's prospects" for that many, then run `Get-ChainBatch` again.

### 2. Assign rotation rows

For each prospect in the batch, one at a time, `Get-RotationRow -LaneDir <lane> -Key <key> -Rows <row count>`. Do all of them before any stage starts. A prospect that already has a row keeps it.

### 3. Run the stages

For each prospect, from its `NextStage`:

1. `contact-discovery` (status `selected`). When it returns with `contacts.md` written, `Set-ProspectStatus <lane> <key> contacts-found -Actor agent`.
2. `collateral-prep` (status `contacts-found`). When it returns with the pack complete, `Set-ProspectStatus <lane> <key> pack-ready -Actor agent`.

Prospects may run in parallel, one subagent each. After each subagent returns, `Add-ChainTelemetry` for that stage and prospect from what it reports (minutes, tokens, sub-skills that ran, result). A stage that fails: record the result, leave the status, report the prospect in the summary.

### 4. Build the review batch

For every prospect at `pack-ready`, first write its email and WhatsApp outbox files, following outreach-send's "Send a prospect's pack" step 1 but not queuing. The outbox files and `portal-answers.md` are the items; approvals are recorded against them.

- **Email:** each `outbox/email*.txt` becomes a mailbox draft with `Save-EmailDraft -OutboxPath <file>`. Keep the id it returns, with its file.
- **WhatsApp:** list each `outbox/whatsapp*.txt`.
- **Portal:** one posting at a time, open it, read the screening questions without answering, write the proposed answers to `prospects/<folder>/portal-answers.md`, close it. Needs bypass mode. A guard refusal stops that item; report it.

Then write one summary: for each item, the prospect, channel, file and version (`Get-FileHash` first 12 characters), and the route label. Label an email address that is only inferred, or a role inbox, as `inferred` or `role inbox`. Say where the drafts are. Ask: "Say yes, or yes except <items>." **Stop and wait.** This is the only stop.

### 5. On the owner's answer

For each approved item, in order:

1. **Email:** `Copy-DraftToOutbox -OutboxPath <file> -Id <id>`. A missing or duplicate draft throws; hold that item back, report it, and go on.
2. `Add-Approval -LaneDir <lane> -ItemPath <file> -Decision approved` (use `rejected` for a named exception). Do this after the copy-back so the version is the one that goes.
3. When every item of a prospect is approved, `Set-ProspectStatus <lane> <key> approved -Actor agent`. A prospect with a held-back or excepted item stays `pack-ready`.
4. Queue approved email and WhatsApp outbox files with outreach-send's `Add-ToSendQueue`. The sender's cap and order decide when each goes.
5. Hand approved portal items to outreach-send in a chain run, which fills each posting from `portal-answers.md`. Submit one at a time.

### 6. Return

One line per prospect and item: queued with time, submitted, held back, excepted or failed, with the reason. Then the telemetry file path. End with `Run complete — <lane>, chain <run id>.`
