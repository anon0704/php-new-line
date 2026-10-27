---
title: WhatsApp contacts like email - Plan
type: feat
date: 2026-10-27
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# WhatsApp contacts like email - Plan

## Goal Capsule

- **Objective:** when a prospect has two usable WhatsApp numbers, both get a first WhatsApp, a few days apart, the same way two email contacts each get a first email.
- **Means:** a WhatsApp contacts list in `contacts.md` and a WhatsApp 1 / WhatsApp 2 pack form, mirroring the email chain (KTD1, KTD2).
- **Authority:** this Product Contract, then `AGENTS.md`, then `docs/plans/2026-10-26-1737-feat-first-email-chain-v3-plan.md` for the email pattern being mirrored.
- **Stop if:** a change needs lane-specific text in a general skill.
- **Finishes and ships:** lfg opens the PR for U1–U3; the owner merges. U4 goes to the outreach-send session. U5 runs in the workspace after merge.

## Product Contract

### Summary

Contact discovery lists up to two WhatsApp numbers per prospect, most direct first. Collateral prep writes one first WhatsApp per listed number, worded differently. The second waits the lane's `follow_up_days`, as Email 2 does.

### Problem Frame

Packs carry one WhatsApp to one number, even when research finds several. Only the first is reached today.

### Requirements

**Contact discovery**

- R1. `contacts.md` holds one WhatsApp contacts list of at most two Singapore mobiles tied to the company or its people, most direct first: a decision-maker's own mobile, then the company's own WhatsApp number, then other company mobiles. Each line names whose number it is, its source and its published or inferred label.
- R2. A number also listed for an unrelated company stays off the list unless the prospect's own pages publish it.

**Collateral prep**

- R3. Collateral prep writes one first WhatsApp per WhatsApp contacts line: WhatsApp 1 to the first, WhatsApp 2 to the second, worded differently, on the lane's WhatsApp angle. With one listed number, WhatsApp 1 only.
- R4. Each WhatsApp keeps its Message 1, Message 2 headings, and the pack check confirms the WhatsApp 1 / WhatsApp 2 form (KTD2).

**Sending (built by the outreach-send session)**

- R5. WhatsApp 2 goes to its own number the lane's `follow_up_days` after WhatsApp 1's last log row, as Email 2 does; with no WhatsApp 1 row it is not due. No other condition.
- R6. WhatsApp 2 is refused when its number equals WhatsApp 1's. Each message counts toward the daily cap; a stop holds WhatsApp 2 and resume sends it under the cap.

**Process**

- R7. General skills hold nothing lane-specific; the angle and timing stay in each `lane.md`.
- R8. After merge, the current packs with two usable numbers get their WhatsApp contacts lists and WhatsApp 2.

### Key Decisions

- **WhatsApp follows the email SOP: every listed number gets a first WhatsApp, spread over days.** Governs R1, R3, R5. (session-settled: user-directed — chosen over one WhatsApp per pack to one number: every found number should be reached, spread over days)
- **The sending changes go to the outreach-send session.** Governs R5, R6. (session-settled: user-directed — chosen over editing outreach-send here: those sessions own the sender, as with U8)

### Scope Boundaries

- Follow-up WhatsApps to the same number are component 6.
- Calls and LinkedIn are unchanged.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **List shape.** A `WhatsApp contacts` list sits after `Email contacts` in the `contacts.md` layout (`.claude/skills/contact-discovery/references/contacts-record.md`), one line per number in R1's order. At most two, like the email list (see the email plan's KTD1); the R1 order replaces seniority because a number's holder is often unnamed.
- KTD2. **Handoff form.** The 1 → 4 row in `docs/architecture.md` gains WhatsApp 1 / WhatsApp 2 headings when the list has two lines, each naming its number and holding its Message N headings; a one-number pack keeps today's single WhatsApp item. WhatsApp 2 waits the lane's `follow_up_days`. The 2 → 1 row names the WhatsApp contacts list beside the Email contacts list.
- KTD3. **Versions.** Contact discovery moves to version 3 and collateral prep to version 4, in each skill's description and the component rows of `docs/plans/engine-implementation-plan.md` (the email plan's KTD7).
- KTD4. **Outbox names.** WhatsApp 1's messages stay `whatsapp.txt`, `whatsapp-2.txt`, `whatsapp-3.txt`; WhatsApp 2's are `whatsapp2.txt`, `whatsapp2-2.txt`…, as Email 2 is `email-2.txt`.
- KTD5. **Evals.** Each skill gets one new skill-creator case, run with the pre-edit skill as baseline; the existing cases rerun unchanged. (session-settled: user-directed — chosen over no evals: every skill edit goes through skill-creator)

### Sequencing

U1, U2 and U3 land in one PR, merged only after U4: today's sender would send a new pack's WhatsApp 2 to WhatsApp 1's number. U5 runs after both merge.

---

## Implementation Units

### U1. Contact discovery lists WhatsApp contacts

- **Goal:** contacts.md carries an ordered WhatsApp contacts list.
- **Requirements:** R1, R2, R7; KTD1, KTD3, KTD5.
- **Dependencies:** none.
- **Files:**
  - `.claude/skills/contact-discovery/SKILL.md`
  - `.claude/skills/contact-discovery/references/contacts-record.md`
  - `.claude/skills/contact-discovery/evals/make-fixture.ps1`
  - `.claude/skills/contact-discovery/evals/ranks-two-whatsapp-numbers/` (new case)
- **Approach:**
  1. Add the WhatsApp contacts item to the record layout and replace the Calls/WhatsApp Readiness line's recipient wording with a pointer to the list.
  2. In SKILL.md step 3a, replace text so the number search feeds the list's order and R2's exclusion.
  3. Bump the description to version 3.
- **Patterns to follow:** the Email contacts item and the `ranks-two-most-senior` case.
- **Test scenarios:**
  - Findings with a director's mobile, the company's website WhatsApp and a third company mobile: the list holds the director's mobile first and the website WhatsApp second, and the third stays elsewhere in the record.
  - A number the findings show listed for two unrelated companies and not on the prospect's own pages is not on the list.
  - A director's mobile that is also the website WhatsApp gives one line, not two.
  - Existing cases `ranks-two-most-senior`, `reuses-name-on-working-domain` and `inbox-only-when-no-one-named` pass as before.
- **Verification:** the new case passes on the edited skill and fails on the snapshot; the existing cases do not regress.

### U2. Collateral prep writes WhatsApp 1 and WhatsApp 2

- **Goal:** one first WhatsApp per WhatsApp contacts line.
- **Requirements:** R3, R4, R7; KTD2, KTD3, KTD5.
- **Dependencies:** U1 (list shape).
- **Files:**
  - `.claude/skills/collateral-prep/SKILL.md`
  - `.claude/skills/collateral-prep/evals/make-fixture.ps1`
  - `.claude/skills/collateral-prep/evals/pack-check-whatsapp-two-numbers/` (new case)
- **Approach:**
  1. Step 3: read the WhatsApp contacts list with the Email contacts list.
  2. Step 5: brief one WhatsApp per line, worded differently, on the lane's WhatsApp angle.
  3. Step 7.3: with two listed numbers, the pack check confirms the WhatsApp 1 / WhatsApp 2 form; otherwise it checks as today.
  4. Bump the description to version 4.
- **Patterns to follow:** the Email 1 / Email 2 sentences in steps 5 and 7.3, and the `pack-check-email` case.
- **Test scenarios:**
  - A pack with two listed numbers and only one WhatsApp fails the pack check, naming the missing WhatsApp 2.
  - A pack with two listed numbers and WhatsApp 1 / WhatsApp 2 headings, each with its number and Message headings, passes.
  - A pack whose WhatsApp 2 repeats WhatsApp 1 word for word fails.
  - A pack with one listed number, or no WhatsApp contacts list, and today's single WhatsApp item passes.
  - Existing cases pass as before.
- **Verification:** the new case passes on the edited skill and fails on the snapshot; existing cases do not regress.

### U3. Architecture and engine plan record the form

- **Goal:** the handoffs and version rows match U1 and U2.
- **Requirements:** R4; KTD2, KTD3.
- **Dependencies:** none.
- **Files:** `docs/architecture.md`, `docs/plans/engine-implementation-plan.md`.
- **Approach:** replace the 1 → 4 and 2 → 1 row text per KTD2; replace the two component version labels per KTD3.
- **Test expectation:** none -- documentation; the two standing reviewers check it.
- **Verification:** both rows name the WhatsApp contacts list and the WhatsApp 1 / WhatsApp 2 form.

### U4. Outreach-send sends WhatsApp 2 (outreach-send session)

- **Goal:** WhatsApp 2 reaches its own number after the gap.
- **Requirements:** R5, R6; KTD4.
- **Dependencies:** the WhatsApp 1 / WhatsApp 2 form on the U1–U3 branch (KTD2); U8 of the email plan, whose Email 2 queue this mirrors.
- **Files:** owned by the outreach-send session (`.claude/skills/outreach-send/` and its scripts).
- **Approach:** mirror U8's Email 2 handling for WhatsApp 2, with outbox names that do not collide with Message N files (KTD4).
- **Test scenarios:**
  - WhatsApp 1 and WhatsApp 2 to different numbers both send, each message counting toward the cap; WhatsApp 2's messages never go to WhatsApp 1's number.
  - WhatsApp 2 is queued `follow_up_days` ahead and is not due before `follow_up_days` after WhatsApp 1's log row, nor with no WhatsApp 1 row.
  - WhatsApp 2's number equals WhatsApp 1's: WhatsApp 2 is refused.
  - A stop holds WhatsApp 2; resume sends it overdue under the cap.
  - A pack with WhatsApp 1 only (1–3 messages) behaves as today.
- **Verification:** the outreach-send session's evals and its own PR.

### U5. Apply to the current packs (workspace, after merge)

- **Goal:** the two current packs with two usable numbers carry both.
- **Requirements:** R8.
- **Dependencies:** U1–U4 merged.
- **Files:** the two prospect folders in the workspace (`contacts.md`, `text-pack.md`, `workings.md`).
- **Approach:**
  1. Rebuild each WhatsApp contacts list by R1 and R2 from the existing contacts.md findings.
  2. Keep the owner-reviewed text with the number it was written for, under whichever heading R1 gives that number; draft the other number's WhatsApp per R3.
  3. Run the pack check; no status change, nothing sent.
- **Test expectation:** none -- applies the reviewed method; the pack check is the gate.
- **Verification:** both packs pass the pack check and the owner reviews WhatsApp 2.

---

## Verification Contract

| Gate | Applies to | Done signal |
|---|---|---|
| skill-creator evals vs pre-edit snapshot | U1, U2 | New cases pass on the edit and fail on the snapshot; existing cases do not regress |
| Standing reviewers (lane vs general; engine boundaries) | Every review round | No blocker; each round fixes blockers only |
| Simplification pass | After the last review round | Nothing added that a blocker did not need |
| Local CI (`Invoke-LocalCI.ps1`) | Before push and merge | Green record for the merged commit |
| Owner review | U5 | The owner reviews the two WhatsApp 2 drafts |

## Definition of Done

- U1–U3 are merged with green local CI, passing skill-creator runs and clean standing reviews.
- U4 is merged with its test scenarios passing.
- U5 is applied and reviewed by the owner.
- No lane-specific text is in a general skill, and no snapshot, eval workspace or abandoned draft is left in the repo.
