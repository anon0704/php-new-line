---
title: Send List - Plan
type: feat
date: 2026-10-27
topic: send-list
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Send List - Plan

## Goal Capsule

- **Objective:** Every approved first-contact item has a place on one send list. The list sends email and WhatsApp within the legal 27 a day in the engine's priority order, submits job-portal applications in step with the companies reached, and reports each morning what went out and what is waiting.
- **Means:** More scripts and data inside outreach-send (component 4): order and share rules on the existing send queue, a lock, a move-or-swap command, a portal runner and a morning report.
- **Product authority:** The owner (Letitia Ng).
- **Open blockers:** None.

## Product Contract

### Summary

The send list holds every item the owner has approved, however many there are, and works through them day by day. Each day allows at most 27 emails and WhatsApps for the whole business. Up to 7 of those slots go to follow-ups. The rest go to first contacts, shared equally between lanes, in the order the prospect engine ranked them. Job-portal applications have no legal cap. Each one goes out once its company's first email or WhatsApp has gone. The owner gets a WhatsApp report at 8:30 each morning.

### Problem Frame

More prospects become ready than the daily cap allows. The owner has over 20 ready now, and each chain run adds more. The existing queue already spreads email and WhatsApp over days within the 27. But it has no priority order, no share between lanes, no limit on follow-ups and no lock. Nothing can move an item, portal applications are not on it, and the owner gets no report. The independent architect review (27 Oct 2026) placed this inside outreach-send, not in a new component.

### Actors

- A1. **Owner:** approves items, reorders the list when she wants, reads the morning report and spot-checks the logs.
- A2. **Sessions:** Claude sessions that may reorder the list on the owner's behalf.
- A3. **Sender:** the scheduled task that sends due emails and WhatsApps.
- A4. **Portal runner:** a short scheduled Claude session that submits due portal applications in Chrome.

### Key Decisions

- **The send list stays inside outreach-send (component 4).** It is sending's job, so it is not a new component, a chain step or a separate skill. Governs R1–R16. (session-settled: user-approved — chosen over a new orchestrator component, on the independent architect's advice: one job per engine, no new boundary.)
- **A lock, not an orchestrator.** Anyone may change the list, one at a time. Governs R8. (session-settled: user-approved — chosen over a single always-running manager program, which adds something to build and watch for a list with a few edits a day.)
- **One business, one number, one 27.** The cap counts every email and WhatsApp from the business, whatever the number or mailbox. Governs R3. (session-settled: user-directed — chosen over a second number for follow-ups, which would exceed the legal bulk line the 27 keeps under.)
- **At most 7 follow-ups a day.** Unused follow-up slots go to first contacts that day. Governs R4. (session-settled: user-directed — chosen over follow-ups first or first contacts first.)
- **The engine's priority carries through.** Within a lane, the earliest pick batch goes first, and the engine's best-ranked prospect goes first within a batch. Lanes get equal shares. Governs R5, R6. (session-settled: user-approved — chosen over strict oldest-first across lanes and over owner-set lane shares.)
- **Portal applications follow the company.** A company's portal application goes in the next portal run after its first email or WhatsApp has gone. A company with only a portal route takes one first-contact slot. There is no separate portal limit. Governs R10, R11. (session-settled: user-directed — chosen over a fixed daily portal number.)
- **The first month keeps the owner's one check.** Portal answers are approved in the chain's review batch. Unattended portal runs without that check come later. Governs R12. (session-settled: user-directed — the fully unattended runner is the end state, not the test month.)

### Requirements

**What the list holds**

- R1. Every approved first-contact item is on the list, however many are ready, until it is sent or held back.
- R2. Follow-ups (Email 2, WhatsApp 2) join the list when they fall due, `follow_up_days` after the first send, as today.

**Each day's emails and WhatsApps**

- R3. At most 27 emails and WhatsApps a day go out across all lanes of the business.
- R4. At most 7 of the 27 are follow-ups. Unused follow-up slots go to first contacts that day.
- R5. First-contact slots are shared equally between lanes that have items ready. A lane's unused share goes to the others.
- R6. Within a lane, items go in the prospect engine's order: the earliest pick batch first, and within a batch the engine's best-ranked first.
- R7. Send times stay random between 9:00 and 20:00 Singapore time.

**Changing the list**

- R8. Only one writer changes the list at a time, whether the sender, the owner's command or a session.
- R9. The owner or a session can move an item to another day or swap two items. The 27 and the 7 still hold.

**Job-portal applications**

- R10. A company's portal application is due once its first email or WhatsApp has been sent.
- R11. A company with only a portal route takes one first-contact slot that day.
- R12. A portal runner submits due applications in short runs, hourly between 9:00 and 21:00. It uses the answers approved in the review batch. A CAPTCHA, sign-in page or guard refusal stops that application and is reported.

**The morning report**

- R13. At 8:30 each morning the owner gets one WhatsApp covering the day before: companies reached, emails sent, WhatsApps sent, responses, follow-ups sent and portal applications submitted. It also gives the backlog: items waiting, and the date the last one is due to go.
- R14. If the sender or portal runner did not run, the report says so rather than showing zeros. A missing report is itself the warning.
- R15. The report does not count toward the 27.

**Auditing**

- R16. The send logs stay the permanent record the owner spot-checks. The system builds nothing else for the audit.

### Key Flows

- F1. **A day of sending**
  - **Trigger:** 9:00 Singapore time.
  - **Steps:** The day's slots are filled: due follow-ups up to 7, then first contacts shared by lane in the engine's order. Each item goes at its random time. Each portal application whose company has started goes in the next hourly portal run.
  - **Outcome:** Up to 27 emails and WhatsApps are sent. Items that did not fit move to the next day, keeping their order.
  - **Covers:** R3–R7, R10–R12.
- F2. **The owner moves an item**
  - **Trigger:** The owner or a session asks to send something earlier or later.
  - **Steps:** The move or swap takes the lock and re-checks the day's 27 and 7.
  - **Outcome:** The item is on its new day, or the move is refused with the reason.
  - **Covers:** R8, R9.

### Acceptance Examples

- AE1. **Covers R3, R4, R5.** Two lanes have 30 and 10 first contacts ready, and 9 follow-ups are due. Today sends 7 follow-ups and 20 first contacts, 10 from each lane. The other 2 follow-ups and 20 first contacts move to tomorrow.
- AE2. **Covers R6.** Two prospects in the same lane were picked in the same batch, ranked 1 and 2. Rank 1 goes on an earlier day or in the same day's slots.
- AE3. **Covers R10.** A company has an email and a portal application. The portal application is not submitted before the email's send is logged.
- AE4. **Covers R14.** The PC was off all day. The morning report says the sender did not run.

### Success Criteria

- The owner sees every ready item accounted for, with the date the backlog clears.
- No day exceeds 27 emails and WhatsApps, and none exceeds 7 follow-ups.
- The morning report arrives at 8:30 every day of the first month.

### Scope Boundaries

- Unattended portal runs without the owner's batch check are the end state, not this plan's first month. The bypass-mode limit stays as recorded in the engine plan.
- No second sending number or account.
- Replies are counted for the report but not handled. Handling them is component 6.
- No dashboard. The report is a WhatsApp message.

<!-- ce-section: work-relationships -->
### How This Work Fits Together

- **Chain controller:** feeds approved items to this list; already built (component 5 version 1).
- **Responses (component 6):** the report counts replies; acting on them stays with component 6.
- **Unattended portal runs:** depend on a permitted way to fill portal forms without broad bypass mode.

### Outstanding Questions

**Deferred to Planning**

- How the engine's rank within a pick batch is recorded so the list can read it (R6). Today `prospects.csv` holds `rank_reason` text, not a number.
- Where the morning report's "responses" count comes from, since replies are recorded through prospect-engine statuses (R13).
- How the portal runner is scheduled on this PC, and how it keeps Chrome signed in (R12).

All three are answered in KTD1, KTD5 and KTD6 below.

## Planning Contract

Research: a read of `SendQueue.psm1`, `SendLog.psm1`, `Send-WhatsApp.psm1`, `Register-SendTasks.ps1`, `Select-Prospects.ps1`, `Register.psm1` and the outreach-send skill. The Product Contract above is unchanged.

### Key Technical Decisions

- KTD1. **The pick rank is written at pick time.** `Select-Prospects.ps1` already selects in rank order; it now passes `-Reason "rank <n>"` to the `selected` status change, so `prospect-log.csv` holds each pick's batch date and rank (R6). No new register column.
- KTD2. **One planner re-plans the whole list.** `Update-SendPlan -WorkspaceDir` recomputes the `due` of every unsent, unpinned queue row across all lanes from today on, by R3–R7 and R11: per day, follow-ups up to 7 (earliest due first), then first contacts shared equally between lanes, each lane in pick-batch then rank order, at random times in the window. `Add-ToSendQueue` calls it after adding; `Invoke-DueSends` calls it once per day before the first send. Rows a person moved are pinned and keep their day.
- KTD3. **A queue lock, separate from the send lock.** `Invoke-WithQueueLock` opens `send-queue.lock` in the workspace exclusively; every queue write (`Add-ToSendQueue`, `Update-SendPlan`, `Invoke-DueSends`' rewrite, move and swap) runs inside it. It is separate from `send.lock` because `Start-Send` takes that one inside `Invoke-DueSends` (R8).
- KTD4. **Move and swap pin rows.** `Move-SendItem -Key -Channel -File -To <date>` and `Switch-SendItems` set the row's `note` to `pinned`, re-check the target day's 27 and 7, and refuse with the reason when it is full (R9).
- KTD5. **Portal items join the queue.** Approved portal items are queued with channel `portal` and no due time until the company's first email or WhatsApp send is logged; then they are due at once (R10). A portal-only company is due on the day the planner gives it, and takes one first-contact slot (R11). `Get-DuePortalItems` lists what the portal runner should submit. The legal 27 still counts only email and WhatsApp.
- KTD6. **The portal runner is a scheduled headless Claude session** (withdrawn 2026-10-28: not registered; portal runs happen on request in an app session until hands-off submission is tested). `Register-SendTasks.ps1` gains an hourly 9:00–21:00 task that runs Claude Code in print mode with the outreach-send skill's "portal run" job: it submits each due portal item one at a time from `portal-answers.md`, through `Start-Send` and `Complete-Send`. The task's permission mode is set by the owner when she runs the registration script; this plan does not set bypass mode for her (R12).
- KTD7. **The morning report skips the log and cap.** `Send-MorningReport` builds the R13 counts from the send logs and `prospect-log.csv`, and sends one WhatsApp through WAHA to a new `OWNER_MOBILE` setting, outside the send log and cap (R15). `Invoke-DueSends` and the portal runner touch a `last-run` stamp; a stamp older than the day before makes the report say the sender did not run (R14). A new 8:30 task runs it.

### Implementation Units

- U1. **Pick rank recorded.** Files: `scripts/prospect-engine/Select-Prospects.ps1`, `tests/select.tests.ps1`. Tests: three picks log `rank 1`, `rank 2`, `rank 3` on their `selected` rows.
- U2. **Queue lock and planner.** Files: `scripts/outreach-send/SendQueue.psm1`, `tests/send-queue.tests.ps1`. Tests: AE1 (7 follow-ups, 20 first contacts split 10 and 10, the rest tomorrow); AE2 rank order; a lane with fewer items gives its share to the other; a pinned row keeps its day; queue writes take the lock.
- U3. **Move and swap.** Files: `SendQueue.psm1`, `tests/send-queue.tests.ps1`. Tests: a move to a full day is refused; a swap pins both; a pinned row survives a re-plan.
- U4. **Portal items in the queue.** Files: `SendQueue.psm1`, `tests/send-queue.tests.ps1`. Tests: AE3; a portal-only company takes one slot; portal rows never count toward the 27.
- U5. **Morning report.** Files: `scripts/outreach-send/MorningReport.psm1` (new), `Send-MorningReport.ps1` (new), `Register-SendTasks.ps1`, `Set-SendSettings.ps1`, `Test-SendSetup.ps1`, `docs/setup.md`, `tests/morning-report.tests.ps1` (new). Tests: counts from fixture logs; AE4 "sender did not run"; the report writes no send-log row.
- U6. **Portal runner and skill.** Files: `Register-SendTasks.ps1`, `.claude/skills/outreach-send/SKILL.md` and evals. Through skill-creator: jobs "show the list" (by day, with backlog end date), "move or swap" (the U3 commands), and "portal run" (KTD6). Evals: show the list, a refused move, a portal run that stops on a CAPTCHA.
- U7. **Records.** Files: `docs/architecture.md` (send list in component 4's handoffs, the queue lock), `docs/plans/engine-implementation-plan.md` (component 4 row).

Order: U1 and U5 (independent) → U2 → U3 and U4 → U6 → U7. Each unit is its own commit.

## Verification Contract

- `pwsh -NoProfile -File tests/<name>.tests.ps1` for `select`, `send-queue`, `morning-report` and every other suite; then the governance `Invoke-LocalCI.ps1`.
- skill-creator's full eval workflow for outreach-send: with-skill against the pre-change version, benchmark; one fix round on blockers.
- Each review round: a lane-content reviewer and an engine-boundary reviewer, plus a correctness reviewer; loop on blockers at most once, then one simplification pass.
- Not covered: a real WhatsApp report to the owner's phone, and a real scheduled portal run. Both happen when the owner registers the tasks.

## Definition of Done

- U1–U7 merged with green local CI and the cross-model review line in the PR body.
- `Add-ToSendQueue` on any number of approved items places every one, within the 27 and the 7, in the engine's order.
- The owner's 8:30 report is ready to register with `Register-SendTasks.ps1`.
