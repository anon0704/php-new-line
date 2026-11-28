---
title: Daily-target chain loop - Plan
type: feat
date: 2026-11-13
topic: daily-target-chain-loop
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Daily-target chain loop - Plan

## Goal Capsule

- **Objective:** Each day's send target is met without the owner starting runs: fresh headless chain runs of about 10 prospects each keep going until the day's cap is reached, then rest until the next morning.
- **Means:** a repo-held loop script that starts the runs, plus a day-total measure and a refused-item rule in the sender (KTD1 to KTD3), driven by the loop (KTD4).
- **Product authority:** the owner. Every decision marked `session-settled` was made by her in chat.
- **Execution profile:** code; test-first for the day-load and refused-item rules, smoke check for the loop script.
- **Stop conditions:** a settled decision is found unworkable; or the chain-run skill's word or line count against `main` cannot be held.
- **Open blockers:** none.

## Product Contract

### Summary

A loop starts one headless chain run at a time, each handling about 10 prospects one by one, and repeats until sends done plus cap places queued for today reach the day's cap. It then pauses until 07:00 Singapore time the next day and pings the owner. A queue item the sender refuses because its pack is at fault is surfaced to the owner and stops counting toward the day.

### Problem Frame

On 13 Nov the headless run stopped after 20 prospects because a count limit written into its runbook said so, not because the target was met. Supply was never the limit: `bca-contractors` holds about 17,900 qualified companies and `job-portals` about 1,100. The first relaunch also showed that a headless run ends the moment its main turn ends, so a run waiting on a background subagent silently stops.

The interim loop lives in a scratchpad script, and the run's instructions live in a gitignored runbook that sessions cannot edit, so neither is reviewable or shared with PHP's IT team. That loop also counts LinkedIn items toward the target although the cap covers email and WhatsApp only. And a queue item the sender refuses, such as AGP Law's email (a leftover placeholder in its text), stays in the queue overdue: it looks queued, is never sent, and can take a daily slot at each re-plan.

### Key Decisions

- **The target is the day's cap, not a prospect count.** (session-settled: user-directed — chosen over a fixed number of prospects: "run until 54 a day is met until the next day, that's our safety margin".) Governs R1, R4.
- **Small fresh batches, not one long session.** (session-settled: user-directed — chosen over one session for the whole day: "smaller group, higher quality"; also limits context growth.) Governs R6, R7.
- **The cap is read, not copied.** The loop reads the existing daily cap, so the 54 override and its end on 30 Nov need no change in the loop. Governs R2.
- **Refused items are surfaced, not auto-repaired.** (session-settled: user-approved — chosen over repairing text inside the loop: fixing a pack is the pack stage's job.) Governs R14, R15, R16.
- **A plain script the owner can stop, not a scheduled task.** (session-settled: user-approved — chosen over a scheduled task: a silently dead headless run is easy to miss there.) Governs R4, R5.

### Requirements

**Daily target**

- R1. The loop starts fresh chain runs, one at a time, until the day total reaches the day's cap, then starts no more that day.
- R2. The day's cap is the existing daily cap, override included; the loop holds no target of its own.
- R3. The day total is the email and WhatsApp sends logged today plus the cap places the email and WhatsApp items still queued for today will use (a WhatsApp item with two unsent messages uses two); LinkedIn, portal and call items and refused items are not counted.
- R4. After the target is met the loop pauses until 07:00 Singapore time the next day, then resumes with no manual restart, and pings the owner when it pauses.
- R5. The owner can stop the loop at any time, and a stopped loop leaves every prospect at a status the next run resumes from.

**Batches and quality**

- R6. Each run is a fresh headless session that processes about 10 prospects, one at a time; the batch size is one setting with default 10.
- R7. Every stage runs in a fresh Sonnet medium-effort subagent in the foreground, and a run never ends its turn while a prospect is unfinished: it ends only after writing its closing log line.
- R8. A pack changed after its independent review is reviewed again before approval; a pack that fails review is not queued and the reason is logged.
- R9. Each prospect gets one log line and no other long report is written.
- R10. A run takes part-way prospects first, then new picks; only `bca-contractors` is picked while job portals are paused, and the lanes are one setting the owner can change.

**Notifications and stops**

- R11. The owner gets one short Telegram line per prospect (chain-run step 5.5) and one when the loop pauses for the day or stops for any reason.
- R12. The loop stops and pings the owner when a run ends without its closing line, or when two batches in a row add nothing to the day total.
- R13. The existing Chrome guard is unchanged: a run that cannot reach exactly one connected browser retries, then stops with a logged reason.

**Refused queue items**

- R14. A queue item the sender refuses for a reason only a pack fix clears (a leftover placeholder, a failed pack check) is marked refused with its reason, is not counted in the day total, and takes no daily slot at re-planning until its pack is fixed; an item refused for a passing reason (the day's cap, the 30-day limit, a send window, approval pending) stays planned and counted.
- R15. The owner is pinged once per refused item with the company, channel and reason.
- R16. When the pack is fixed and its item is queued again, it rejoins planning with no manual queue edit.

**Where it lives**

- R17. The loop and its settings live in the repo, and the headless run's instructions come from the chain-run skill, not from a gitignored runbook or a launch prompt.

### Acceptance Examples

- AE1. **Covers R1, R2, R3.** With a cap of 54, 25 email and WhatsApp sends logged, 19 cap places queued for today, 2 LinkedIn sends and 1 refused item, the day total is 44 and the loop starts another batch. At 54 it starts none.
- AE2. **Covers R4.** The target is met at 15:00. No run starts until 07:00 the next day, and the owner got one pause ping.
- AE3. **Covers R12.** A run ends without its closing line. The loop stops and the owner is pinged with the last log line.
- AE4. **Covers R14, R15, R16.** AGP Law's email is refused for a leftover placeholder. The owner gets one ping, the item is not in the day total and holds no slot at the next re-plan. After the pack is fixed and queued again it is planned as normal.

### Scope Boundaries

- Out: the Chrome extension pairing problem, job-portal sending (paused until the owner logs in), any change to the cap rules or the hook-arm weights.
- Out: automatic repair of a refused item's text; the pack stage owns that.
- Out: a scheduled-task launcher.

### Dependencies / Assumptions

- Assumption: the daily restart hour is 07:00 Singapore time.
- Assumption: two batches in a row adding nothing is the right stall signal, and about 10 prospects is the right batch size; both are settings the owner can tune.
- Assumption: LinkedIn items stay outside the 54, as the cap rules already state (verified in `scripts/outreach-send/SendLog.psm1`, `Get-DailyCap`).
- The repo's working rules bind the build: skill changes go through skill-creator for structure only, two independent reviewers per engine change, fixes replace or remove text, and word and line counts against `main` hold or fall. Moving runbook content into the chain-run skill must therefore replace text, not add to it.

### Sources / Research

- `docs/plans/2026-11-05-1318-feat-backlog-clearance-requirements-plan.md`: the 54 cap override, the 60 ceiling and the 7-day window rule.
- `scripts/outreach-send/SendLog.psm1`: `Get-DailyCap`, `Get-SentToday`, and `Test-Sendable`, which refuses a placeholder.
- `scripts/outreach-send/SendQueue.psm1`: `Invoke-LaneDue`, which keeps a refused row in the queue with its note.
- `.claude/skills/chain-run/SKILL.md`: the headless paragraph and step 5.5.

---

## Planning Contract

**Product Contract preservation:** unchanged. Planning adds nothing to R1 to R17.

### Key Technical Decisions

- KTD1. **Refused state is derived from the outbox file, not stored.** A shared check returns the pack-fault reason (a leftover placeholder in a text item) for a queue row, and the planner, the sender and the day-load measure all call it. Nothing is marked on the row, so fixing the file clears it (R16) with no queue edit. The only pack fault the sender detects today is a placeholder, so that is the check; a pack that failed its pack check never reaches the queue. A WhatsApp row is checked on every one of its message files. Governs R14, R16. Chosen over a `refused` note on the row: a stored marker needs its own clearing path and can go stale.
- KTD2. **A pack-fault row is held the way a no-hook-arm row already is.** `Update-SendPlan` keeps it in the queue and gives it no day's room; `Invoke-LaneDue` keeps it before the run's one send per channel is spent. Verified: the sender sets that per-channel flag before the send throws, so an overdue refused row earlier in a lane's file blocks every later email in the same run. Governs R14.
- KTD3. **The day-total measure lives in the sender engine.** `Get-DayTotal` in `scripts/outreach-send/SendQueue.psm1` returns sends today (`Get-SentToday`) plus the `Get-RowWeight` sum of email and WhatsApp rows due today or earlier that are unsent, hooked and not pack-fault; the loop only calls it. The existing `Get-DayLoad` (pinned-row weights for the move and swap cap checks) is left unchanged. The sender owns cap knowledge; the chain engine owns running. Governs R1, R2, R3.
- KTD4. **The loop is one script with its decisions in small pure functions.** `scripts/chain/Start-ChainLoop.ps1` takes parameters with defaults (batch 10, lanes `bca-contractors`, wake hour 7, stall limit 2); the target is `Get-DailyCap`. Pure functions decide the next action from the day load, the cap, the last run's output and the stall count, so tests need no `claude` call. (session-settled: user-approved — chosen over a scheduled task.) Governs R1, R4, R5, R12.
- KTD5. **The loop's launch prompt names only the lane, the batch number and that the run is headless.** Everything else comes from the chain-run skill's headless paragraph, which passes the batch size to `Get-ChainBatch` as a new `-Batch` input: part-way prospects first, then new picks up to the batch size. The skill's owner-named-number path is not used, since it drops part-way prospects. Governs R6 to R10, R17.
- KTD6. **A run is finished when its output ends with the skill's own closing line `Run complete — <lane>, chain <run id>.`** The loop reads the run's captured output; no log file is parsed. Governs R12.
- KTD7. **The refused-item ping is latched in a gitignored file under `.local/chain-run/`**, one line per item id per day, so each refused item is pinged once. Governs R15.

### Assumptions

- `owner-services` is the sibling folder of this repo's main checkout, and `python telegram_send/cli.py "<line>"` run there sends the ping; a ping error is logged and the loop carries on.
- The loop keeps the interim loop's launch settings: Sonnet, medium effort, `--chrome`, permissions bypassed by the owner's choice.

### Risks

- The pack-fault check is the sender's own placeholder test, which matches any square-bracket text. AGP Law's `[2018]` may be a legitimate case citation, so a law firm's email could be held for a false positive. Out of scope here; the ping's reason line lets the owner see it. Worth a separate look at narrowing the check.
- The interim loop in the owner's terminal keeps running until she swaps it for this one; the two must not run at once.

---

## Implementation Units

### U1. Shared pack-fault check

**Goal:** One function returns the pack-fault reason for an outbox file, used by the sender's refusal and by later units.

**Requirements:** R14, R16. **Dependencies:** none.

**Files:** `scripts/outreach-send/SendLog.psm1`; `tests/send-log.tests.ps1`.

**Approach:**
- Move the placeholder test now inline in `Test-Sendable` into `Get-PackFault`, returning the same reason text.
- `Test-Sendable` calls it and returns its result unchanged; export the function.

**Patterns to follow:** the existing `Test-Sendable` helper style and its tests.

**Test scenarios:**
- Covers AE4. A text outbox file holding `[2018]` returns a reason naming the placeholder.
- A clean text file, a PDF and a PNG return an empty string.
- A missing file returns an empty string (`Test-Sendable` still reports it as not found).
- `Test-Sendable` returns the identical reason string as before for the placeholder case.

**Verification:** the existing send-log tests still pass unchanged.

### U2. Planner and sender hold pack-fault rows

**Goal:** A pack-fault row takes no day's room and cannot spend a run's one send.

**Requirements:** R14, R16. **Dependencies:** U1.

**Files:** `scripts/outreach-send/SendQueue.psm1`; `tests/send-queue.tests.ps1`.

**Approach:**
- `Update-SendPlan`: skip a row whose file has a pack fault, with the same comment-and-continue the no-hook-arm row uses.
- `Invoke-LaneDue`: keep such a row and emit a `held: pack fault` line before the per-channel flag is set, like the no-hook-arm line.
- A WhatsApp row is checked on each of its message files (`Get-WhatsAppMessages`), returning the first reason; one small helper in this module serves the planner, the sender and U3.

**Patterns to follow:** the no-hook-arm hold in both functions.

**Test scenarios:**
- A WhatsApp row with a placeholder only in its second message file is held.
- Covers AE4. A queued row with a placeholder gets no due day at re-plan and takes no cap place from the day it would have used.
- A due row with a placeholder is held and a later clean email in the same lane still goes in that run.
- Covers AE4. After the placeholder is removed from the file, the next re-plan gives the row a day with no queue edit.
- A transient refusal (cap reached) leaves the row planned and counted, unchanged.

**Verification:** the existing send-queue tests pass and the new scenarios fail before the change.

### U3. Day-total measure, send-window check and refused-item list

**Goal:** One call returns the day total, one says whether today's send window is still open, and one lists refused items for the owner ping.

**Requirements:** R2, R3, R4, R15. **Dependencies:** U1, U2.

**Files:** `scripts/outreach-send/SendQueue.psm1`; `tests/send-queue.tests.ps1`.

**Approach:**
- `Get-DayTotal` per KTD3, across all lanes; the cap is not part of it (the caller reads `Get-DailyCap`). The existing `Get-DayLoad` is not touched.
- `Test-SendWindowOpen` answers from the sender's own window and end hour, so the loop never keeps its own copy of the hours.
- `Get-RefusedItems` returns company key, channel, lane and the pack-fault reason for each queued row with a fault.
- Export all three.

**Test scenarios:**
- Covers AE1. 25 logged email and WhatsApp sends, rows worth 19 places due today or earlier, 2 logged LinkedIn sends and 1 pack-fault row give 44.
- A WhatsApp row with two unsent messages counts 2; a portal row counts 0.
- A row due tomorrow and a no-hook-arm row are not counted.
- A pack-fault row appears in the refused list and not in the day total.
- The send window reports closed at and after the sender's end hour and open before it.
- `Get-DayLoad` returns the same result as before for a fixture with pinned rows.

**Verification:** the day total equals what `Update-SendPlan` would place for today on the same fixture.

### U4. The loop script

**Goal:** `Start-ChainLoop.ps1` runs batches until the day's cap, sleeps to the next 07:00, pings, and stops on the safety conditions.

**Requirements:** R1, R4, R5, R6, R10, R11, R12, R15. **Dependencies:** U3.

**Files:** `scripts/chain/Start-ChainLoop.ps1`; `scripts/chain/Chain.psm1` (the pure decision function and the `-Batch` input of `Get-ChainBatch`); `tests/chain.tests.ps1`; `docs/setup.md` (one line on starting and stopping it).

**Approach:**
- `Get-ChainBatch` gains `-Batch`: part-way prospects first, then `NewPicksNeeded` is the batch size less those working, replacing the lane's daily target when given (KTD5).
- Pure function `Get-LoopAction` returns one of `run`, `rest`, `stop` with its reason, from day total, cap, whether today's send window is open (U3), the last run's output tail and the no-progress count; a closed window or a met target gives `rest`.
- The script loop: ping new refused items once (KTD7); apply the action; on `run`, update the main checkout from `main` (fast-forward only), start `claude -p` with the KTD5 prompt and the interim loop's settings, capture output to a gitignored file; on `rest`, ping once and sleep to the next 07:00 Singapore time; on `stop`, ping once with the reason and the last line of the run's output.
- Ctrl-C ends the loop between or during runs; the next run resumes from statuses.

**Patterns to follow:** the interim loop's launch line and `Chain.psm1` function style.

**Test scenarios:**
- Covers AE1. Day load below the cap gives `run`; at or above gives `rest`.
- Covers AE2. `rest` computes the next 07:00 Singapore time, across midnight and when started before 07:00.
- Covers AE3. Output without the closing line gives `stop` with the last line as its reason.
- Two runs in a row that leave the day total unchanged give `stop`; one such run does not.
- Day total below the cap with the send window closed gives `rest`, not `run`.
- `Get-ChainBatch -Batch 10` with 3 part-way prospects returns them and `NewPicksNeeded` of 7; with 12 part-way it returns `NewPicksNeeded` of 0.
- Execution note: smoke-check the script with the `claude` call replaced by a stub, since the real run needs the owner's Chrome.

**Verification:** a stubbed run covers `run`, `rest` and `stop` paths without a network call.

### U5. Chain-run skill carries the headless rules

**Goal:** The skill's headless paragraph holds the rules the runbook and launch prompt held, with no growth in size.

**Requirements:** R6, R7, R8, R9, R10, R13, R17. **Dependencies:** U4 (the `-Batch` input); KTD6 (the closing line).

**Files:** `.claude/skills/chain-run/SKILL.md`.

**Approach:**
- Through the skill-creator skill, for structure only.
- Count words and lines of the file first, and again after the edit.
- In the headless paragraph, replace its existing wording (the browser-error stop clause, and the step 1 text that sends a named number down the picks-only path) with: batch size from the caller's number, passed to `Get-ChainBatch -Batch`; every subagent in the foreground; no end of turn while a prospect is unfinished; re-review after any pack fix before approval; use the one connected browser, retrying the browser list three times 20 seconds apart before stopping; end by writing the closing line `Run complete — <lane>, chain <run id>.` (KTD6).
- Remove any step wording the new paragraph makes redundant so the word and line counts do not rise against `main`.

**Execution note:** two independent reviewers per round (lane content only in `lane.md`; each engine in its own job).

**Test scenarios:** `Test expectation: none -- skill text; checked by the word and line count against main and by review.`

**Verification:** word and line counts against `main` hold or fall; the headless paragraph names the closing line the loop reads.

---

## Verification Contract

- Local gate: `Invoke-LocalCI.ps1 -Repo <worktree>` from the governance repo, before any push.
- Tests: `tests/send-log.tests.ps1`, `tests/send-queue.tests.ps1` and `tests/chain.tests.ps1` run as the local gate runs them.
- Counts: word and line counts of `.claude/skills/chain-run/SKILL.md` against `main` hold or fall.
- Review: two independent reviewers per round on the engine changes, then one simplification pass; the cross-model gate (`Invoke-CrossModelReview.ps1 -Repo <worktree> -Base main -NativeReviewClean`, one pass) after native review is clean, its verdict line in the PR body.
- No real send, no real `claude` run and no Telegram message from any test.

## Definition of Done

- R1 to R17 hold, and AE1 to AE4 are covered by a passing test or the stubbed smoke check.
- Local gate green; native review clean; cross-model verdict recorded in the PR body.
- Skill counts at or below `main`; no dead or abandoned code left in the diff.
- The interim loop is untouched; the owner swaps it on her say.
- The PR is open and not merged.
