---
name: chain-run
description: Run a lane's whole first-contact chain for one batch and stop once, at the owner's hook review. Resumes part-way prospects, picks new ones, runs contact discovery and collateral preparation, approves A and B+ items itself, lists B- items in the hook review. Use whenever the user asks to run the chain, run a lane end to end, resume an interrupted run, or answers a hook review ("B yes all", "B yes except ..."), even if they only name the lane. Do not use for one stage alone (use prospect-engine, contact-discovery, collateral-prep or outreach-send).
---

# Chain run

One run per lane batch, stopping at the owner's B- review.

**No owner present** (headless run): skip the stop in step 4 and run step 5 for its A and B+ items. B- items stay `pack-ready` with the hook review written; at the end ping the owner as in step 5.5: `<n> B- hook(s) waiting in working/hook-review-<lane>.md`. The run ends when your turn does: subagents in the foreground, never end the turn with a prospect unfinished, and re-review a pack changed after its independent review. Use the one connected browser (retry the browser list 3 times, 20 seconds apart). Log STOP and end when: M: is unavailable; no browser is connected; a guard refusal is not resolved in one step; three prospects in a row fail the same way; a tool error repeats twice; the time limit passes.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`. Lane facts (daily target, rotation table, pack items, portal rule) come from `lane.md`.

## Inputs

1. Lane from the request; ask only if unclear.
2. The owner's answer at the hook review (the three forms in step 4).

## Rules

- Move each prospect from its `prospects.csv` status; a re-run continues there.
- Only this session writes CSVs, after a subagent returns. Subagents never write the register, rotation, telemetry or approval files; outreach-send writes the queue and send logs via its scripts.
- Every stage subagent: `model: sonnet`, `effort: medium`, set explicitly. Tell it this is a chain run and to follow its skill in full; pass the context block (lane, rules sections read, sender settings checked, rotation row).
- No stop before the hook review. A prospect that cannot finish is reported; others carry on.
- The run approves A and B+ items itself once collateral-prep's independent review and pack check pass; B- items only by the owner's `B` answer. Never approve, queue or submit any other item.
- A guard refusal stops that item and is reported; never route around it.
- No handoff notes; telemetry rows only.

## Setup (once per run)

1. Check this session runs in the engine repository and `WORKSPACE_DIR` is set; if not, stop.
2. Read `AGENTS.md`, the lane's `lane.md`, and the `rules/messaging.md` sections `AGENTS.md` lists. Note the rotation table's row count; with none, skip "Assign rotation rows".
3. Check the sender settings are present (`SENDER_NAME`, `SENDER_TITLE`, `SENDER_EMAIL`, `SENDER_MOBILE`, `BRAND_DIR`). Never print a value; stop and name any missing one.
4. Load the modules:

```
Import-Module ./scripts/chain/Chain.psm1, ./scripts/prospect-engine/Register.psm1
```

5. Set the run id to the start time, `YYYY-MM-DD-HHMM`, and run `Start-ChainRun -LaneDir <lane> -RunId <run id>` (`Add-Approval` refuses an unnamed approval without it). **Read `references/telemetry.md`** for the columns.

## Workflow

### 1. Get the batch

`Get-ChainBatch -LaneDir <lane>`, with `-Batch <n>` when a batch size is named, returns the part-way prospects (each with its folder and `NextStage`) and `NewPicksNeeded`: the daily target, or `n`, less those part-way. If above 0, follow prospect-engine's "Pick today's prospects" for that many, then run it.

### 2. Assign rotation rows

For each prospect in the batch, `Get-RotationRow -LaneDir <lane> -Key <key> -Rows <row count>`. Do all before any stage starts; a prospect with a row keeps it.

### 3. Run the stages

For each prospect, from its `NextStage`. Before collateral-prep, skip `contacts-found` or `pack-ready` prospects with no mobile, email or LinkedIn route in `contacts.md`: `Set-ProspectStatus <lane> <key> qualified -Actor agent`.

1. `contact-discovery` (status `selected`). On return with `contacts.md`, `Set-ProspectStatus <lane> <key> contacts-found -Actor agent`.
2. `collateral-prep` (status `contacts-found`). On return with the pack check passed, `Set-ProspectStatus <lane> <key> pack-ready -Actor agent`; if the check failed, the stage failed.

Attended, prospects may run in parallel, one subagent each. After each returns, `Add-ChainTelemetry` for that stage and prospect. A failed stage: record the result, leave the status, report it.

### 4. Build the review batch

Dispatch outreach-send (settings as in Rules) for the job "build review batch" on every prospect in the batch at `pack-ready`. It writes the outbox files, B- email drafts and `portal-answers.md`, and returns the items with their arms. Then `Add-Approval -LaneDir <lane> -ItemPath <file> -Decision approved` for each file of every A and B+ item, then steps 5.3 and 5.4 for them.

Then write one summary: for each of those items, the prospect, arm, channel, file, version, route label and result; for each LinkedIn item, the recipient, type, InMail credit yes/no and text. B- items: only the hook review's path and counts, and where drafts are. If it lists items, ask: "Hook review: B yes all, B yes except <n>, B <n>: <note>." **Stop and wait.**

### 5. On the owner's answer

1. Dispatch outreach-send (same settings) for "after yes", call 1, *copy back*, on the review's email items. Hold back any item it reports as failed.
2. Apply the `B` lines with `Add-HookReviewAnswer -LaneDir <lane> -Reply <lines>`; `Approved` items go on through steps 3 and 4, `Redraft` ones to collateral-prep with their note.
3. When every item of a prospect is approved or has no route in `contacts.md`, `Set-ProspectStatus <lane> <key> approved -Actor agent`. A held-back or excepted item keeps its prospect `pack-ready`.
4. Dispatch outreach-send for "after yes", call 2, *queue and submit*, on the approved items. The sender's cap and order decide when each goes; approved LinkedIn items are sent one at a time.
5. Ping the owner per prospect from the owner-services repo: `python telegram_send/cli.py "<company>: queued <channels> (<arm>)"` (LinkedIn: "built"), or `"<company>: failed, <reason>"` if any item was held back or failed; on error, log and continue.

### 6. Return

One line per prospect and item: queued, submitted, held back, excepted or failed, with the reason. The telemetry file path. Run `pwsh -File scripts/calls/Update-CallTracker.ps1` and give its first line. End with `Run complete — <lane>, chain <run id>.`
