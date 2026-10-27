---
title: Chain Controller - Plan
type: feat
date: 2026-10-27
topic: chain-controller
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Chain Controller - Plan

## Goal Capsule

- **Objective:** The owner starts one run for a lane and gets back a batch of complete first-contact packs, ready for one near-final check. Her single "yes" then sends every item in the batch, with no other stop in the chain.
- **Means:** A chain skill (component 5 version 1) that moves each prospect forward from its status in the lane register, running prospect engine, contact discovery, collateral preparation and the send hand-off as one batch.
- **Product authority:** The owner (Letitia Ng). Only the chain controller is in scope. The send list (daily ordering, swaps, the 27-message cap) and the owner's morning report are a separate, later brainstorm.
- **Open blockers:** None.

## Product Contract

### Summary

A chain skill takes a lane's `daily_target` worth of prospects from pick to review without stopping. It decides each prospect's next stage from the prospect's status in the register, so an interrupted run resumes where it left off. The run ends with one review batch: email drafts in the sending mailbox, WhatsApp text in each pack, and portal screening answers next to each proposal. The owner's one "yes" approves the batch and hands every item to the sender.

### Problem Frame

Each engine component works on its own, but the first end-to-end run (chain test 1, 27 Oct 2026, bca-contractors) showed the joins are where the chain fails. The prospect engine, contact discovery and collateral preparation each repeat the same setup checks, rule reading and handoff notes. Parallel agents guessed the angle rotation row three different ways. Collateral preparation stopped the chain to wait for an angle review the owner no longer wants. Subagents ran at default effort and silently skipped steps unless told otherwise. The run report and raw notes are in the workspace at `lanes/bca-contractors/reports/chain-test-1-2026-10-27.md` and `chain-test-1-raw-notes.md`.

The owner's end state is a fully automated chain she audits afterwards, with a morning report. That is at least a month away. The test month needs a chain the owner starts herself, which stops once, near the end.

### Actors

- A1. **Owner:** starts a run, does the one near-final check, says "yes" (or "yes except …"), audits afterwards.
- A2. **Chain skill:** runs the stages for the batch and builds the review batch.
- A3. **Stage skills:** prospect-engine, contact-discovery, collateral-prep and outreach-send, each doing its own job unchanged except where this plan says.
- A4. **Sender:** the outreach-send scripts, which send within the daily cap. Their ordering and cap rules belong to the send-list plan.

### Key Decisions

- **The chain moves each prospect from its register status, not from its own progress record.** A crashed or stopped run resumes by being run again. The same rule lets a timer drive it later. Governs R3, R4. (session-settled: user-approved — chosen over a chain skill that keeps its own progress, and over a headless script controller: one command now, safe resume, and an easy later step to unattended runs.)
- **One batch "yes" replaces the rule that there is no bulk approval.** The plan rewrites the "no bulk approval" and "a named human approves every send" text rather than adding an exception to it. Governs R11, R12. (session-settled: user-approved — chosen over a yes per prospect and over no approval at all.)
- **Collateral preparation's early angle review is removed from the chain.** The owner's near-final check is the only stop. Governs R7.
- **Cut the plain repeats now and measure the heavy steps.** Shared setup and rule reading happen once per run and per-stage handoff notes go. Deep-research and the ideate, brainstorm, plan and work production chain stay until a Sonnet-medium run measures them. Governs R5, R6, R16. (session-settled: user-approved — chosen over cutting the heavy steps now on test 1's figures, which came from the wrong model and effort.)
- **Fix only the handover gaps that break the chain, and log the rest.** Governs R8, R9, R10, R18. (session-settled: user-directed — chosen over fixing all eight test-1 gaps, or none.)
- **The run size comes from the lane's `daily_target`.** The owner sets it with the 27-message cap in mind. The sender's cap absorbs any overshoot. Governs R2. (session-settled: user-directed — chosen over naming N per run or filling the cap.)

### Requirements

**Starting and running**

- R1. The owner starts a run by naming the lane. The chain needs no other input to reach the review batch.
- R2. A run takes the lane's `daily_target` prospects, counting prospects already part-way through the chain before picking new ones.
- R3. For each prospect, the chain decides the next stage from the prospect's status in `prospects.csv` and runs stages until the prospect is ready for review. Any status the chain needs that does not exist yet is added to the architecture's status rules.
- R4. Running the chain again after an interruption continues each prospect from its current status, with no stage repeated for a prospect that already finished it.
- R5. Every stage runs on Sonnet at medium effort, set explicitly for each subagent, and every subagent is told to follow its skill in full.
- R6. The chain does the shared setup once per run: checking the repository and settings, reading `AGENTS.md`, the lane's `lane.md` and the required `rules/` sections. It passes what each stage needs to that stage instead of each stage re-reading it.

**Stage hand-offs**

- R7. In a chain run, collateral preparation goes straight from the selling case to production without waiting for the owner.
- R8. The chain assigns each prospect its angle rotation row from one lane-level record, so parallel prospects never share or guess a row.
- R9. Facts the prospect engine already holds for a pick (registry email, workhead names, current company name) reach the prospect folder, so later stages do not re-read raw downloads.
- R10. A pack handles a missing route explicitly: with no WhatsApp contact the pack has no WhatsApp item, and an Email contacts line that is only an inferred address or a role inbox is labelled as such in the review batch.

**The owner's check and the "yes"**

- R11. When the batch is ready, each email sits as a draft in the sending mailbox with its recipient, subject and inline image. Each WhatsApp item sits in its pack's text, and each portal item has its proposal and proposed screening answers in the prospect folder.
- R12. The owner's one "yes" approves every item in the batch. The chain records one `approvals.csv` row per item and sets `approved`. "Yes except X" holds named items back.
- R13. An email is sent as its mailbox draft stands at the time of the "yes", and the pack file is updated to match, so the record shows what went out.
- R14. After the "yes", portal applications are filled with the proposed answers and submitted one posting at a time, with no stop for the owner.
- R15. After the "yes", every other approved item is handed to the sender. The sender's daily cap and order decide when each goes.

**Measurement and records**

- R16. Each run writes one telemetry record per stage per prospect: time, token use where the host exposes it, and the sub-skills that actually ran. That gives one format across the chain instead of four.
- R17. Stages in a chain run write no per-stage handoff notes.
- R18. All eight test-1 handover problems and the skill-following problems are recorded as future work in `docs/plans/engine-implementation-plan.md`, including those this plan does not fix.

**Build process**

- R19. The chain skill is created, and stage-skill changes are made, with skill-creator, following the house format of the existing engine skills.
- R20. Each review round includes an independent reviewer who checks that nothing lane-specific sits outside `lane.md`. Review-and-fix loops continue only on blockers, and a simplification pass follows the last fix.

### Key Flows

- F1. **Test-month run**
  - **Trigger:** The owner asks for a chain run on a lane.
  - **Steps:** The chain does the shared setup once (R6), picks or resumes `daily_target` prospects (R2–R4), runs contact discovery and collateral preparation for each (R7–R10), builds the review batch (R11) and tells the owner it is ready.
  - **Outcome:** Every prospect in the batch is ready for review, or is reported with the reason it is not.
  - **Covers:** R1–R11, R16, R17.
- F2. **The owner's check**
  - **Trigger:** The review batch is ready.
  - **Steps:** The owner reads the mailbox drafts, the WhatsApp text and the portal answers, edits drafts in place if she wants, then says "yes" or "yes except …" (R12, R13). Approved items go to the sender (R15) and portal items are submitted one by one (R14).
  - **Outcome:** Every approved item is either sent or waiting in the sender for its turn.
  - **Covers:** R12–R15.

### Acceptance Examples

- AE1. **Covers R4.** A run stops after contact discovery for 3 of 5 prospects. Running it again skips contact discovery for those 3 and continues them from collateral preparation.
- AE2. **Covers R8.** Five prospects in one lane run in parallel and get five different rotation rows, taken in order from the lane's record.
- AE3. **Covers R12, R13.** The owner changes one word in an email draft and says "yes except one prospect's portal item". The edited email is sent and the pack file matches it. The portal item stays unapproved.

### Success Criteria

- Chain test 2 runs one lane from a single request to a review-ready batch with no stop before the owner's check.
- Its telemetry shows each stage's cost per prospect at Sonnet medium, enough to decide which heavy steps to cut next.

### Scope Boundaries

- The send list is out of scope: its daily ordering, the 27-message cap, swapping or bumping items, and its history. A later brainstorm covers it.
- The owner's morning WhatsApp report goes with the send list.
- Unattended or timed runs are out of scope. The status-driven design allows them later.
- Quality fixes inside a single stage are out of scope: the presence check on JavaScript sites, the LinkedIn contact-info shortcut, owner names from paid registries. They are logged per R18.
- Removing or shrinking deep-research and the production sub-skills waits for test-2 telemetry.

<!-- ce-section: work-relationships -->
### How This Work Fits Together

This plan covers the chain controller. The surrounding breakdown below is the current understanding, not a committed roadmap.

- **Send list:** depends on this plan for the approved items the chain hands over. It owns the cap, the order, swaps and the morning report.
- **Heavy-step optimisation:** depends on this plan's telemetry (R16). Still to decide which sub-skills to cut.
- **Unattended runs:** enabled by the status-driven design (R3, R4). Still to decide the host, and how Chrome stages run without bypass mode.

### Outstanding Questions

**Deferred to Planning**

- How mailbox drafts are created, and how the sender later sends a draft as it stands (R11, R13). Today the engine only writes text files and sends by SMTP.
- Which in-between statuses the chain needs, and where the lane's rotation record lives (R3, R8).
- How screening questions are read before the "yes" when only one portal tab can be open at a time (R11, R14).

All three are answered in KTD1–KTD4 below.

## Planning Contract

Research for this plan: a repo scan of the four stage skills, `Register.psm1`, `SendLog.psm1`, `SendQueue.psm1`, `Send-Email.psm1` and `Select-Prospects.ps1`; a scan of earlier plans for settled rules; and the IMAP standards for drafts (RFC 3501 APPEND and SEARCH HEADER, RFC 4315 UID EXPUNGE, RFC 6154 SPECIAL-USE). The Product Contract above is unchanged.

### Key Technical Decisions

- KTD1. **One new status, `contacts-found`, between `selected` and `pack-ready`.** The chain sets it when contact discovery returns with `contacts.md` written. Contact discovery itself still sets no status. `Test-StatusMove` lets `contacts-found` go back to `qualified` (a dropped pick), as `selected` can. No other new status: `pack-ready` means review-ready (R3, R4, AE1).
- KTD2. **The rotation record is a lane file written only by a script.** `lanes/<lane>/rotation-log.csv` (time, key, row). `Get-RotationRow` returns a prospect's existing row, or the row after the last one used, wrapping at the row count the chain reads from the lane's `lane.md` table. The chain assigns rows to the whole batch, one prospect at a time, before any stage starts (R8, AE2). The rotation rule and table stay in `lane.md`.
- KTD3. **Mailbox drafts are a copy of the outbox file, and the "yes" copies each draft back.** At batch build, each email outbox file becomes a draft in the sending mailbox's Drafts folder (IMAP APPEND with `\Draft`, the same message `Send-OutreachEmail` would send, plus an `X-PHP-Outreach-Id` header). At the "yes", the chain finds each draft by that header, reads its recipient, subject and text, rewrites the outbox file to match (R13), deletes the draft by UID, and queues the outbox file as today. The sender is unchanged, so its placeholder, recipient-in-`contacts.md`, one-send and cap checks apply to what the owner left. Chosen over sending the fetched raw message by SMTP, which needs a new send path and skips those checks. A draft found zero times or twice holds that item back and is reported; the chain never guesses. The image is not editable in the draft; the outbox file's image stands.
- KTD4. **Portal screening questions are read during the batch build, one posting at a time.** For each portal item the chain opens the posting in the single portal tab, reads the screening questions without answering, writes proposed answers to `prospects/<folder>/portal-answers.md`, and closes it. After the "yes", outreach-send fills and submits each posting from that file with no "Shall I proceed" prompt (R14). This needs bypass mode, as now (engine plan, component 5 row). A guard refusal stops that portal item and is reported; the chain never routes around it.
- KTD5. **A chain run is a flag the stage skills read, not a fork of them.** Each stage skill gains one input: when the request says it is a chain run and carries the chain's context block (lane, rules sections read, sender settings checked, rotation row), the skill skips its own setup checks, rule reading, telemetry write and ce-handoff, and collateral preparation skips its step-4 wait (R6, R7, R17). Run alone, every skill behaves as today.
- KTD6. **One telemetry file per lane.** `lanes/<lane>/reports/chain-telemetry.csv` (run, time, key, stage, minutes, tokens, subskills, result), appended only by `Add-ChainTelemetry`, one row per stage per prospect from what each stage subagent returns (R16).
- KTD7. **Approval rows are written by a script.** `Add-Approval` appends to `approvals.csv` with the architecture's columns (time, item, version, decision, note); version is the file name plus the 12-character SHA256 used in `SendLog.psm1`, taken after the KTD3 copy-back. The chain then sets `approved` per prospect, as prospect-engine's "Mark a pack approved" step does (R12).
- KTD8. **Only the chain writes CSVs, one at a time.** Stage subagents may run in parallel, one per prospect, but every register, rotation, telemetry and approval write happens in the chain's own session after a subagent returns (`architecture.md` one-runner rule).
- KTD9. **R9 extends `Select-Prospects -Confirm`.** When it writes `identity.md` it also writes the registry email, workhead names and current company name from the company's evidence rows where a source carries them. A fact missing from the evidence rows is added to the evidence detail at refresh, not read from raw downloads later.

### Implementation Units

- U1. **`contacts-found` status.**
  - Files: `scripts/prospect-engine/Register.psm1`, `tests/register.tests.ps1`, `docs/architecture.md` (status rules).
  - Approach: insert after `selected` in `$script:MainPath`; allow `contacts-found` → `qualified` (sets `skipped`); confirm `Merge-Company` rank and `Complete-Send` still behave.
  - Tests: `selected` → `contacts-found` → `pack-ready`; drop to `qualified`; backward moves refused.
- U2. **Chain scripts.**
  - Files: `scripts/chain/Chain.psm1` (new), `tests/chain.tests.ps1` (new).
  - Functions: `Get-ChainBatch -LaneDir` (part-way prospects first, then how many new picks reach `daily_target`, and each prospect's next stage); `Get-RotationRow -LaneDir -Key -Rows`; `Add-ChainTelemetry`; `Add-Approval`.
  - Tests: AE1 resume order; AE2 five distinct rows in order with wrap; a re-run returns the same row; approval version hash; telemetry columns.
- U3. **Mailbox drafts.**
  - Files: `scripts/outreach-send/Send-Email.psm1`, `tests/send-email.tests.ps1`.
  - Functions: `Save-EmailDraft` (reuses `ConvertTo-MimeMessage` and the `Save-ImapSentCopy` APPEND; Drafts folder from `SENDER_DRAFTS_FOLDER`, else `Drafts`); `Copy-DraftToOutbox` (UID SEARCH HEADER, UID FETCH BODY.PEEK[], rewrite To, Subject and body in the outbox file, then UID STORE `\Deleted` and UID EXPUNGE). Both take `-Caller` for mocked tests.
  - Tests: APPEND framing and byte count; an edited body copied back; zero or two matches refuse; an edited recipient still goes through `Test-Sendable`.
- U4. **Engine facts to the folder (R9).**
  - Files: `scripts/prospect-engine/Select-Prospects.ps1` and its tests.
  - Tests: an evidence row with registry email and workheads appears in `identity.md`; none present writes no empty bullet.
- U5. **Stage skills read a chain run (KTD5, R7, R10).**
  - Files: the four stage skills' `SKILL.md` and evals.
  - Through skill-creator, replacing text rather than adding prose: the chain-run input; collateral-prep skips the step-4 wait and takes its rotation row from the context; its pack check leaves out the WhatsApp item when `contacts.md` has no WhatsApp contact and marks inferred or role-inbox email lines; outreach-send reads `portal-answers.md` in a chain run instead of asking.
  - Tests: rerun each skill's evals against a pre-edit snapshot; add one chain-run eval each.
- U6. **The chain skill.**
  - Files: `.claude/skills/chain-run/SKILL.md`, `references/telemetry.md`, `evals/` with `make-fixture.ps1`.
  - Workflow: setup once → `Get-ChainBatch` → pick if short (prospect-engine) → rotation rows → per prospect, Sonnet-medium subagents told to follow their skill in full: contact discovery (then `contacts-found`), collateral preparation (to `pack-ready`) → build the batch (KTD3 drafts, KTD4 portal answers, one summary listing each item, version and route label) → stop for the owner → on "yes" or "yes except X": copy drafts back, `Add-Approval`, `approved`, queue email and WhatsApp, submit portal items one by one → telemetry rows throughout.
  - Evals: AE1, AE2, AE3; no stop before the owner's check; a missing draft holds one item back.
- U7. **Rules and records.**
  - Files: `docs/architecture.md` (replace "There is no bulk approval" with the batch-yes rule; component 5 handoffs), `AGENTS.md` (approval line), `docs/plans/engine-implementation-plan.md` (component 5 row; the eight test-1 handover problems and the skill-following problems as future work, R18).

Order: U1 → U2 → U3 and U4 (independent) → U5 → U6 → U7. Each unit is its own commit.

## Verification Contract

- `pwsh -NoProfile -File tests/<name>.tests.ps1` for `register`, `chain`, `send-email` and `select-prospects`, all green; then the governance `Invoke-LocalCI.ps1` on the branch.
- skill-creator eval runs for every edited skill (pre-edit snapshot against new) and for `chain-run`; no snapshot or eval workspace left in the repo.
- Each review round: one reviewer checks nothing lane-specific sits outside `lane.md`; one checks each engine stays in its own job. Loop only on blockers, then one simplification pass.
- No prospect or personal data in the diff (`docs/data-boundary.md`).
- Not covered here: a live IMAP probe on the real sending mailbox, and a real portal submission. Both happen in chain test 2.

## Definition of Done

- U1–U7 land through one pull request with green local CI and the cross-model review line in its body.
- The owner can say "run the chain on <lane>" and get a review batch with no earlier stop, and one "yes" queues or submits every approved item.
- Chain test 2 is the acceptance run (Success Criteria).
