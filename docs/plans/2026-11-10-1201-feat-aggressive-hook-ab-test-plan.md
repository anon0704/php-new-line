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

- **Objective:** Find out, with a randomized test in the `bca-contractors` lane, whether a blunt company-specific opener gets more replies per company than today's relevance opener.
- **Product authority:** The owner decides the aggressive arm's limits, the approval gate and when a result counts.
- **Open blockers:** None. The lane switch (`hook_test: on`) and arm-B rule are in the workspace `lane.md`; they only take effect once this change is merged.

## Product Contract

### Summary

Two arms in `bca-contractors`: control (today's opener) and a blunt opener built on a sourced fact about the company. The engine splits companies evenly when they are picked; both channels follow the company's arm; the owner names the first 50 aggressive items; replies per company decide the result.

### Problem Frame

Eric asked on 28 Oct for openers that make a prospect react. The lane gets about 1 reply per 30 companies reached (a small-sample estimate), so "this opener works better" needs a controlled comparison. An even/odd split on the UEN last digit was rejected: on the real register the digit is not uniform (digit 0 about a third over-represented; arm B 9,440 against A 8,707), and assignment by record number is predictable and rated high risk of bias.

### Key Decisions

- **Two arms only.** (session-settled: user-approved — chosen over three arms and a rematch: only two arms can reach a readable result at 15–20 companies a day.) Governs R1, R10.
- **Scope is `bca-contractors`, email and WhatsApp.** (session-settled: user-approved — chosen over email-only and both lanes.) Governs R1, R2.
- **Aggressive means framing, not claims.** (session-settled: user-directed — chosen over neutral facts and estimate-based claims: facts are sourced and kept internal.) Governs R4–R6.
- **The owner names the first 50 aggressive items.** (session-settled: user-directed.) Governs R7.
- **The engine assigns each arm, balanced, and stores it.** (session-settled: user-directed — chosen over the UEN last-digit split: see Problem Frame.) Governs R1.

### Requirements

**Assignment**
- R1. Each `bca-contractors` company picked after the test is switched on gets arm A (control) or B (aggressive) from a coin flip forced to the lagging arm once the arms differ by 2; the arm is stored in the register's `hook_arm` column and never changes.
- R2. A company's email and WhatsApp use its arm; lane, channels, pitch, image and ask are otherwise the same.
- R3. Control is the current opener in `rules/messaging.md` and `lane.md`.

**The aggressive arm**
- R4. Arm B opens with blunt, pointed framing of a fact about the company, replacing the relevance opener; pitch and ask follow as today.
- R5. Each fact is sourced in the selling case for internal reference; the message need not cite it.
- R6. No unprovable claims about the company or its people: no estimated turnover, review-based claims or alleged problems. A fact may open arm B only if it is public and checkable in the selling case, and the opener states it without judging the company's quality, cost or fault.

**Approval and safety**
- R7. The first 50 arm-B items (a multi-message WhatsApp counts once) need the owner to name them; after that a bare yes covers them.
- R8. Blocks and reports are counted per arm; 3 WhatsApp blocks or reports on arm-B companies pause arm-B WhatsApp.

**Measurement**
- R9. Primary metric: any reply per company reached, hostile replies included (a hostile reply is one the owner records as `-Positive no`; the log calls them not-positive); meetings tracked, not compared.
- R10. Read out once both arms reach 800 companies (about 750 per arm tells 3% from 6% at 80% power, an estimate); before that, no winner is called and the log says "directional".

### Acceptance Examples

- AE1. **Covers R1, R2.** A company confirmed while the test is on gets one arm, used by its email and WhatsApp, that never changes.
- AE2. **Covers R7.** With 49 arm-B items approved, a bare yes cannot approve the 50th; the 51st takes a bare yes.
- AE3. **Covers R8.** With 3 arm-B WhatsApp incidents on record, an approved arm-B WhatsApp is skipped while arm-B emails continue.
- AE4. **Covers R6.** A company whose only strong fact is an estimated turnover does not get that fact in its hook.

### Scope Boundaries

- Deferred: a second round with bolder facts; the same test in `job-portals`.
- Outside: more than two arms, LinkedIn and calls; estimated or alleged claims in any message; picking a winner automatically; the temporary 54-a-day cap and a 12-month send backstop.

### Assumptions

- Companies still unbuilt (status `selected`) when the test is switched on take part; companies with packs already built stay out. The first-50 count is arm-B items with an approved row, a multi-message WhatsApp counting once, whatever happens to them later.
- The WhatsApp pause lifts only when the owner says so: the limit is raised or the incident rows are cleared.
- The pause limit of 3 is the owner's to change.
- Blocks and reports reach the engine only when the owner reports them.

## Planning Contract

### Key Technical Decisions

- KTD1. **One stored assignment owns the arm.** `Set-HookArms` (called by `Select-Prospects.ps1 -Confirm`) stores `hook_arm`; `Get-HookArms` returns the key-to-arm map. Callers read the map. Governs R1.
- KTD2. **The approvals and send paths enforce the gates.** `Add-Approval` refuses a non-`-Named` approval of an arm-B item until 50 are approved; `Invoke-DueSends` skips a paused arm-B WhatsApp while `Test-Approved` stays approval-only. Governs R7, R8.
- KTD3. **Blocks and reports go in `hook-incidents.csv`** (`time,key,channel,kind`), written by `Add-HookIncident` on the owner's word; the status log cannot hold them. Governs R8.
- KTD4. **The read-out extends `Show-ControlLog.ps1`** with the same counts split by arm. Governs R9, R10.
- KTD5. **The switch is a plain `hook_test: on` line in `lane.md`;** missing means off. Governs R1.

## Implementation Units

### U1. Arm assignment

- **Goal:** `Set-HookArms` assigns and stores arms; `Get-HookArms` reads them.
- **Requirements:** R1; KTD1, KTD5. **Files:** `scripts/prospect-engine/Register.psm1`, `scripts/prospect-engine/Select-Prospects.ps1`, `tests/hook-arm.tests.ps1`.
- **Approach:** add the `hook_arm` register column and both functions; flip a coin per company without an arm, forcing the lagging arm at a difference of 2; call from `Select-Prospects.ps1 -Confirm` for kept picks; do nothing when the test is off.
- **Tests:** sixty companies assigned in batches: all have an arm and the arms never differ by more than 2 (AE1); no `hook_test: on`, nothing assigned; assigning again changes nothing; an unknown key is skipped.

### U2. First-50 and WhatsApp-pause gates

- **Goal:** Arm-B items need the owner to name them until 50 are approved; arm-B WhatsApp pauses at 3 incidents.
- **Requirements:** R7, R8; KTD2, KTD3; AE2, AE3. **Depends on:** U1.
- **Files:** `scripts/chain/Chain.psm1`, `scripts/outreach-send/SendQueue.psm1`, `scripts/prospect-engine/Register.psm1`, `tests/chain.tests.ps1`, `tests/send-queue.tests.ps1`, `tests/hook-arm.tests.ps1`.
- **Approach:** add `Add-HookIncident`; add `-Named` to `Add-Approval` with the 50-item check; skip paused arm-B WhatsApp rows while planning and sending so they take no slot and carry no error note; a company with no arm is never gated.
- **Tests:** 49 approved, bare yes on the 50th refused, `-Named` accepted, 51st bare accepted; control items never refused; 3 arm-B WhatsApp incidents skip the WhatsApp while an arm-B email still sends; 2 incidents, or 3 email incidents, do not pause it; a test-off lane behaves as before.

### U3. Per-arm read-out

- **Goal:** The control log shows reached, any reply, not-positive replies, meetings and incidents per arm, and the directional label.
- **Requirements:** R8–R10; KTD3, KTD4. **Depends on:** U1, U2. **Files:** `scripts/prospect-engine/Show-ControlLog.ps1`, `tests/control-log.tests.ps1`.
- **Approach:** split the existing counts by arm when the test is on; a `positive no` reply counts as not-positive and stays inside any reply; print "directional" until both arms reach 800; unchanged output when off.
- **Tests:** two companies per arm with one hostile reply in B; incidents per arm and channel; under 800 in an arm says directional, 800 in both does not; off prints the old output.

### U4. Skill pointers

- **Goal:** collateral-prep builds arm B from the lane's rule; chain-run tells the owner a bare yes skips arm-B items; prospect-engine records a block or report.
- **Requirements:** R2, R4–R7. **Depends on:** U1, U2.
- **Files:** `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/chain-run/SKILL.md`, `.claude/skills/prospect-engine/SKILL.md`.
- **Approach:** through the skill-creator skill for structure only, replace one sentence in each: the `hook_arm` pointer, the `-Named` clause, the `Add-HookIncident` line. No lane-specific wording; word and line counts do not rise against `main`.

## Verification Contract

- `pwsh -NoProfile -File tests/<name>.tests.ps1` for `hook-arm`, `chain`, `send-queue`, `control-log`, `select`, `register`.
- `Invoke-LocalCI.ps1` on this repo before any push.
- Two independent reviewers per round (lane-specific content only in `lane.md`; each engine within its own job), then one simplification pass.
- After the first batches, count A and B in `prospects.csv` and report totals only.

## Definition of Done

- Unit tests and the local gate pass on the final commit; skill word and line counts hold or fall against `main`.
- No outreach ran, nothing was sent, no prospect data is committed.
- A PR is open and nothing is merged.

## Risks

- The pause can lag: blocks and reports are known only when the owner reports them.
- 800 per arm (1,600 companies) at 15–20 a day takes about 11–15 weeks of sending, plus a 14-day reply window.
- The first-50 gate holds only while the chain-run agent passes `-Named` for items the owner named.

## Sources

- Robins group (WhatsApp), 27 Oct 16:55; 28 Oct 18:17–18:42; 30 Oct 11:16.
- `rules/messaging.md` (hook definitions; no winner without evidence) and `lanes/bca-contractors/lane.md` in the workspace.
- A/B testing research report for outreach openers (session output, not committed).
