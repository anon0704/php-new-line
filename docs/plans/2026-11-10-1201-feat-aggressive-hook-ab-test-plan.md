---
title: Aggressive Hook A/B Test - Plan
type: feat
date: 2026-11-10
topic: aggressive-hook-ab-test
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Aggressive Hook A/B Test - Plan

## Goal Capsule

- **Objective:** Find out, with a randomized test in the `bca-contractors` lane, whether an aggressive company-specific opening gets more replies per company than today's relevance opener.
- **Means:** Assign each company an arm when it is picked, gate arm-B approval and WhatsApp use through the existing approvals and send paths, and read results from the existing control log (KTD1, KTD2, KTD4).
- **Product authority:** The owner decides the aggressive arm's wording limits, the approval gate and when a result counts. Eric's request of 28 Oct 2026 in the Robins group is the origin; the owner's answers in this session set the boundaries.
- **Open blockers:** Three owner-approved workspace edits must exist before the test runs: switch on the lane's hook test and add the arm-B rule in `lane.md`, one line in `rules/messaging.md`, and confirm the guardrail limit (Documentation / Operational Notes). The engine change itself is not blocked.

## Product Contract

Product Contract preservation: changed at the owner's direction. R1 and its Key Decision (arm from the UEN last digit, no record) are replaced by a stored, balanced assignment, because the digit is not uniform in the register; R10 reads out at 800 companies per arm, from the research; R7 gains one qualifier (a multi-message WhatsApp counts once).

### Summary

Run a two-arm test in `bca-contractors`. Control keeps today's opener. The aggressive arm opens with blunt framing of a fact about the company. Companies are split into balanced arms by the engine when they are picked, both channels follow the company's arm, and the owner approves the first 50 aggressive messages by name before they go out. Replies per company reached decide the result, with a guardrail on blocks and reports.

### Problem Frame

Eric asked on 28 Oct for openings that make a prospect react, such as company history, hiring history, Glassdoor or turnover, instead of the AI pitch, because any reply starts a conversation. The lane has about 1 reply per 30 companies reached (28–30 Oct, an estimate from a small sample), so a claim that one opener works better needs a controlled comparison. `rules/messaging.md` already bars calling channel differences a test or declaring a winning angle without suitable evidence.

### Key Decisions

- **Two arms only: control and one aggressive hook.** (session-settled: user-approved — chosen over three arms and a two-round rematch: only two arms can reach a readable result at about 15–20 companies a day.) Governs R1, R10.
- **Scope is `bca-contractors`, email and WhatsApp.** (session-settled: user-approved — chosen over email-only and both lanes: most data, most WhatsApp, one buyer type.) Governs R1, R2.
- **Aggressive means framing, not claims.** (session-settled: user-directed — chosen over neutral facts and estimate-based provocation: Eric intends bold, aggressive messages, but the owner limits them to sourced facts used internally.) Governs R4, R5, R6.
- **The owner approves the first 50 aggressive messages.** (session-settled: user-directed — added by the owner to the proposed guardrail.) Governs R7.
- **The engine assigns each arm, balanced, and stores it on the company's register row.** (session-settled: user-directed — chosen over the UEN last-digit split: the digit is not uniform in the register, with digit 0 about a third over-represented and arm B 9,440 against A 8,707, and assignment by record number is predictable and rated high risk of bias.) Governs R1.

### Requirements

**Assignment**
- R1. Each `bca-contractors` company picked after the test is switched on gets an arm, A (control) or B (aggressive), from a coin flip forced to the lagging arm once the arms differ by 2; the arm is stored in the register's `hook_arm` column and never changes.
- R2. A company's email and WhatsApp messages all use its assigned arm; lane, channels, pitch, standalone image and ask are otherwise the same in both arms.
- R3. Control is the current opener, as `rules/messaging.md` and the lane's `lane.md` define it.

**The aggressive arm**
- R4. The aggressive arm opens with blunt, pointed framing of a fact about the company, in place of the relevance opener; the pitch and ask follow as today.
- R5. Each fact used is sourced in the prospect's selling-case file for internal reference; the message does not have to cite it.
- R6. No message makes an unprovable claim about the company or its people: no estimated turnover, review-based claims or alleged problems.

**Approval and safety**
- R7. The first 50 aggressive-arm messages, emails and WhatsApps counted together (a multi-message WhatsApp counts once), are held until the owner approves them; afterwards they follow the normal audit basis.
- R8. Blocks, reports and hostile replies are counted per arm, and a set count of WhatsApp reports or blocks pauses the aggressive arm on WhatsApp.

**Measurement**
- R9. The primary metric is any reply per company reached, hostile replies included, compared between the arms. Meetings booked are tracked but not compared.
- R10. The read-out comes once both arms have reached 800 companies (about 750 per arm tells 3% from 6% at 80% power, an estimate); before then no winner is called and the result is labelled directional.

### Acceptance Examples

- AE1. **Covers R1, R2.** Given a company picked while the test is on, when it is confirmed, it gets one arm that its email and WhatsApp both use and that never changes.
- AE2. **Covers R7.** Given 49 aggressive messages already approved, when the 50th is approved by a bare "yes", it is refused until the owner names it; the 51st is covered by a bare "yes".
- AE3. **Covers R8.** Given the aggressive-arm WhatsApp block-or-report count has reached the limit, when an approved aggressive WhatsApp comes due, it does not send while aggressive emails continue.
- AE4. **Covers R6.** Given a company whose only strong fact is an estimated turnover, when its aggressive hook is drafted, that fact is not used.

### Scope Boundaries

**Deferred for later**
- A second round testing bolder facts against a winning aggressive arm.
- The same test in `job-portals`.

**Outside this plan**
- More than two arms, LinkedIn and calls.
- Estimated turnover, review-based or alleged claims in any message.
- Picking a winner automatically.
- Editing the workspace's `lane.md` or `rules/messaging.md` from this repo.

### Dependencies / Assumptions

- About 15–20 companies a day are reached (Robins group update, 27 Oct 2026); the sizing in R10 is an estimate from a two-proportion comparison at 80% power, not a measured figure.
- Only companies picked after `hook_test: on` take part; companies already picked or sent stay out.
- Replies, blocks and reports reach the engine only when the owner reports them, because the engine reads no inbound messages.
- The guardrail limit is 3 WhatsApp blocks or reports on aggressive-arm companies (an assumption the owner can change).

## Planning Contract

### Key Technical Decisions

- KTD1. **One stored assignment owns the arm.** `Set-HookArms` (called by `Select-Prospects.ps1 -Confirm`) gives each picked company without an arm A or B and stores it in `hook_arm`; `Get-HookArms` returns the key-to-arm map. Callers read the map and never work an arm out themselves. Governs R1.
- KTD2. **The approvals and send paths enforce the gates.** Every send already requires an `approved` row in `approvals.csv`, and the chain-run review batch is agent prose that cannot guarantee a gate. So `Add-Approval` in `scripts/chain/Chain.psm1` refuses a non-named approval of an arm-B item while fewer than 50 are approved, and `Invoke-DueSends` in `scripts/outreach-send/SendQueue.psm1` skips a paused arm-B WhatsApp row. `Test-Approved` stays an approval-only check. Governs R7, R8.
- KTD3. **Blocks and reports go in one append-only log.** The status machine cannot hold them (it refuses replied-to-replied and backward moves, and a `replied` row would inflate R9's reply count), so a small `hook-incidents.csv` in the lane folder holds `time,key,channel,kind` with kind `blocked` or `reported`, written by one function in `scripts/prospect-engine/Register.psm1` on the owner's word. The guardrail counts rows with channel `whatsapp` for arm-B companies; the read-out counts all rows per arm. The file stores no arm. Governs R8.
- KTD4. **The per-arm read-out extends `scripts/prospect-engine/Show-ControlLog.ps1`.** It already counts reached and replied per lane from the register and `prospect-log.csv`; this splits the same counts by arm. Governs R9, R10.
- KTD5. **Hook-test on/off is a plain line in `lane.md`.** `Set-HookArms` reads `hook_test: on` with the plain-line reader the send side uses for `lane.md` lines such as `reply_owner`; a missing file, line or value means off, so lanes and test fixtures without it behave as today. Governs R1.

### Assumptions

- The first-50 count is the number of distinct arm-B email and WhatsApp files with an `approved` row in `approvals.csv`.
- A "named" approval means the caller passes the item explicitly with a new `-Named` switch on `Add-Approval`; a bare "yes" never sets it.

## Implementation Units

### U1. Arm assignment

- **Goal:** `Set-HookArms` gives each picked company an arm and stores it; `Get-HookArms` reads the arms back.
- **Requirements:** R1; KTD1, KTD5.
- **Dependencies:** none.
- **Files:** `scripts/prospect-engine/Register.psm1`, `scripts/prospect-engine/Select-Prospects.ps1`, `tests/hook-arm.tests.ps1`.
- **Approach:**
  - Add `hook_arm` to the register columns, and the two functions beside `Get-ProspectSlug`.
  - Flip a coin per company without an arm; when the arms differ by 2, give the lagging arm.
  - Call `Set-HookArms` from `Select-Prospects.ps1 -Confirm` for the kept picks; it does nothing when the lane's test is off.
- **Patterns to follow:** `Update-Company` and `Invoke-InBatch` in `scripts/prospect-engine/Register.psm1`; assertions in `tests/TestHelpers.ps1`.
- **Test scenarios:**
  - Covers AE1. Sixty companies assigned in batches of six: every one has an arm, and the arms never differ by more than 2.
  - A lane whose `lane.md` lacks `hook_test: on` assigns nothing.
  - Assigning again leaves every arm unchanged, and an unknown key is skipped.
- **Verification:** `tests/hook-arm.tests.ps1` passes.

### U2. First-50 and guardrail gates

- **Goal:** Arm-B items cannot be bare-approved while fewer than 50 are approved, and an arm-B WhatsApp does not send once the incident limit is reached.
- **Requirements:** R7, R8; KTD2, KTD3; AE2, AE3.
- **Dependencies:** U1.
- **Files:** `scripts/chain/Chain.psm1`, `scripts/outreach-send/SendQueue.psm1`, `scripts/prospect-engine/Register.psm1`, `tests/chain.tests.ps1`, `tests/send-queue.tests.ps1`, `tests/hook-arm.tests.ps1`.
- **Approach:**
  - Add `Add-HookIncident` (lane, key, channel, kind) to `Register.psm1`, appending to `hook-incidents.csv` under the lane lock.
  - In `Add-Approval`, when the decision is `approved`, the item's company is arm B and fewer than 50 arm-B items are approved, throw unless `-Named` is set.
  - In `Invoke-DueSends`, while planning, skip an arm-B WhatsApp row once `hook-incidents.csv` holds 3 or more `whatsapp` rows for arm-B companies, so it takes no send slot or cap weight and stays queued without an error note.
  - Find the company's arm from the register row whose prospect folder matches the item; an item whose company has no arm is never gated.
- **Patterns to follow:** `Add-Approval`, `Get-ApprovalRef` and `Get-LatestApprovals` in the same modules; the lane lock in `Add-Approval`.
- **Test scenarios:**
  - Covers AE2. With 49 arm-B approvals, a bare approval of the 50th throws and a `-Named` approval succeeds; with 50 present, a bare approval of the 51st succeeds.
  - A control-arm item is never refused by the first-50 rule.
  - Covers AE3. With 3 `whatsapp` incidents for arm-B companies, an approved arm-B WhatsApp is skipped while an approved arm-B email queued behind it still sends in the same run.
  - With 2 such incidents, or 3 `email` incidents, the arm-B WhatsApp still sends.
  - A lane with the hook test off behaves exactly as before, including `Add-ToSendQueue` queueing an approved batch.
  - An item whose company has no arm is not gated.
- **Verification:** the three test files pass and the existing approval and send-queue tests are unchanged.

### U3. Per-arm read-out

- **Goal:** The control log shows reached, any reply, replies marked not positive, meetings, and blocks or reports per arm.
- **Requirements:** R8, R9, R10; KTD3, KTD4.
- **Dependencies:** U1, U2.
- **Files:** `scripts/prospect-engine/Show-ControlLog.ps1`, `tests/control-log.tests.ps1`.
- **Approach:**
  - Split the existing stage counts by `Get-HookArms` when the lane's test is on, and leave the output unchanged when it is off.
  - Count replies whose `positive` is `no` as the hostile-reply column; they stay inside any reply.
  - Count `hook-incidents.csv` rows per arm and channel.
  - Print "directional" until both arms have reached 800 companies, with the current counts.
- **Patterns to follow:** the existing stage counts and projection in `scripts/prospect-engine/Show-ControlLog.ps1`.
- **Test scenarios:**
  - Two companies in each arm with one `positive no` reply in arm B show reached 2 and 2, any reply 0 and 1, and not-positive 0 and 1.
  - Two incidents on arm-B companies show per arm and channel.
  - With fewer than 800 in an arm the output says directional; with 800 in both it does not.
  - A lane with the test off prints the existing output unchanged.
- **Verification:** `tests/control-log.tests.ps1` passes.

### U4. Skill pointers

- **Goal:** collateral-prep builds an arm-B pack from the lane's hook-arm rule, chain-run tells the owner a bare "yes" does not cover the first 50, and prospect-engine records a block or report.
- **Requirements:** R2, R4, R5, R6, R7, R8.
- **Dependencies:** U1, U2.
- **Files:** `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/chain-run/SKILL.md`, `.claude/skills/prospect-engine/SKILL.md`.
- **Execution note:** Make every edit through the skill-creator skill for structure and practice only, with no scoring or benchmarking.
- **Approach:**
  - In collateral-prep step 5, replace one existing sentence so it names the register's `hook_arm` column as the only source of the arm, applies the lane's hook-arm rule, and records each arm-B fact's source in the selling case.
  - In chain-run step 5, replace one existing line so it says arm-B items need `-Named` until 50 are approved and a bare "yes" skips them.
  - In prospect-engine, replace one existing line so it names `Add-HookIncident` for a reported WhatsApp or email block or report.
  - Keep lane-specific wording out of all three; the arm-B rule itself stays in the workspace `lane.md`.
- **Patterns to follow:** the existing "lane's `lane.md` supplies the angle" wording in `.claude/skills/collateral-prep/SKILL.md`.
- **Test expectation:** none -- skill text; line and word counts against `main` hold or fall.
- **Verification:** counts for the three files do not rise against `main`, and the two independent reviewers pass.

## Verification Contract

| Gate | Command | Applies to |
|---|---|---|
| Unit tests | `pwsh -NoProfile -File tests/<name>.tests.ps1` for `hook-arm`, `chain`, `send-queue`, `register`, `control-log` | U1–U3 |
| Existing suites | the same command for `lane-settings` and `send-log` | U1, U2 |
| Local gate | `Invoke-LocalCI.ps1` from the governance checkout, run on this repo before any push | all |
| Reviewers | two independent reviewers per round: lane-specific content only in `lane.md`; each engine within its own job | all |
| Simplification | one pass after the blocker-only review loop | all |
| Balance check | after the first batches, count A and B in `prospects.csv` and report totals only | U1 |

## Definition of Done

- Each unit's verification passes and the local gate is green on the final commit.
- No outreach ran and no message was sent; no prospect or personal data is committed.
- Skill and doc word and line counts against `main` hold or fall; scripts add only the behavior above.
- The parity totals are reported, with no company named.
- Any abandoned-attempt code is removed, a PR is open and nothing is merged.

## Documentation / Operational Notes

The owner must approve three workspace edits before the test can run; none is made from this repo and the exact wording goes in the PR description:
- Add `hook_test: on` to `lanes/bca-contractors/lane.md` and the arm-B hook rule (blunt framing of a sourced fact, internal sources, R6 limits).
- Add one line to `rules/messaging.md` naming this as a randomized test, so its no-winner-without-evidence rule is met, not contradicted.
- Confirm the guardrail limit of 3, which is an assumption here.

Until those edits exist the lane's setting is off, so the helper returns nothing and the engine behaves as today. `hook-incidents.csv` lives in the lane folder with the other lane CSVs and is never committed.

## Risks

- Blocks and reports are known only when the owner reports them, so the guardrail can lag; WhatsApp bans remain possible.
- At 15–20 companies a day, 800 per arm (1,600 in all) takes about 16–21 weeks of sending, plus a 14-day reply window, so the result comes late; the temporary 54-a-day cap is not meant for this test.
- The first-50 gate holds only while callers pass `-Named` for items the owner actually named; chain-run says so (U4).

## Sources / Research

- Robins group (WhatsApp, `php-outreach` session), 27 Oct 2026 16:55 (companies reached per day), 28 Oct 2026 18:17–18:42 and 30 Oct 2026 11:16.
- `rules/messaging.md` in the workspace: hook, pitch and angle definitions, and the no-winner-without-evidence rule.
- `lanes/bca-contractors/prospects.csv` in the workspace: 18,147 companies; the UEN last digit is not uniform (digit 0: 2,345; other digits 1,660–1,780), so an even/odd split would give arm B 9,440 and arm A 8,707.
- `scripts/chain/Chain.psm1`, `scripts/outreach-send/SendQueue.psm1`, `scripts/prospect-engine/Register.psm1`, `scripts/prospect-engine/Show-ControlLog.ps1`: the existing approvals, send, identity and control-log code.
