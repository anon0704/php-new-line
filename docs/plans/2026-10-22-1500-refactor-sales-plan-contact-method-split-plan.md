---
title: Sales plan and contact method split - Plan
type: refactor
date: 2026-10-22
topic: sales-plan-contact-method-split
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
---

# Sales plan and contact method split - Plan

## Goal Capsule

- **Objective:** `rules/sales-plan.md` holds only the sales plan (engagement, KPIs, operating approach, authority, business policies); the contact-discovery method lives once, in the engine skill.
- **Product authority:** the operator. Basis: independent architect review of 22 Oct 2026 (this session), scored against `docs/architecture.md` Organising principles.
- **Open blockers:** none.

## Product Contract

### Summary

Move engine procedure out of the workspace sales plan into `.claude/skills/contact-discovery/SKILL.md` (and collateral-prep where it is collateral method). The sales plan keeps short business-policy sections and an "Outreach compliance" section. Lane-specific sources move to the lane's `lane.md`; dated history goes to the decision log or is deleted.

### Problem Frame

The sales plan absorbed the full contact-discovery method, test-measurement rules and collateral task briefs. The same method is now written twice (sales plan and skill), which breaks Single Source of Truth, and the operator reads method changes as edits to her sales plan.

### Requirements

- R1. `rules/sales-plan.md` keeps lanes, engagement and KPIs, entry offer, operating approach and capacity, prospect selection policy, meeting support, and authority sentences.
- R2. A short "Contact research policy" section in the sales plan states only business choices: success measure (Singapore mobile tied to the company or a related person; emails and LinkedIn secondary), published-and-tied is enough without verification, fixed-cost data only (no per-credit tools, SMTP probes or caller-ID apps), `contacts.md` is the current contact record, and sending, purchases and account actions need named approval.
- R3. An "Outreach compliance" section in the sales plan states the Do Not Call, PDPA and Spam Control Act conclusions and the number-provenance rule, citing `evidence/dnc-b2b/`, with no dates or "resolved" wording.
- R4. All contact-discovery procedure (search procedure, source order, LinkedIn technique, email checks and labels, number ownership, `contacts.md` structure, channel-readiness checklist, measurement) is stated once, in the contact-discovery skill or a reference file beside it; the skill's existing Telemetry and handoff absorb the sales plan's contact-testing measurement.
- R5. Collateral method still in the sales plan moves to the collateral-prep skill only where that skill lacks it.
- R6. Lane-specific open datasets (BCA and renovation contractors) move from the skill to `lanes/bca-contractors/lane.md`; the skill reads lane.md for sources.
- R7. Stage 7 status and closeout text and dated attributions are removed; anything not already recorded and still needed goes to `evidence/decision-log.md` in its block format.
- R8. Every reference to moved or renamed sections in the repo and workspace (except dated prospect notes and decision-log history) points to the new home.
- R9. Nothing is lost: each sentence of the moved range maps to a destination or a stated deletion reason.

### Key Decisions

- Business-specific policies stay in the workspace rules so the engine skill stays reusable across businesses; technique (including Singapore-format detection) lives in the skill. (session-settled: user-approved — chosen over moving all contact content into the skill: the architect review showed the goal and spending limits are business choices.)
- Compliance conclusions live in a section of `rules/sales-plan.md`. (session-settled: user-directed — chosen over a new `rules/compliance.md`: the operator prefers no new file.)
- The skill waits for access before any research instead of researching while access is fixed. (session-settled: user-directed — chosen over parallel public research: the operator asked that agents stop and ask rather than waste tokens retrying.)

### Scope Boundaries

- No change to the substance of any rule; this is a relocation and de-duplication.
- Dated prospect `workings.md`/handoff notes are history and keep their old section names.
- The email probe stays deferred (contact-discovery-plan item E).

### Success Criteria

- The sales plan reads as a sales plan; a grep for the old contact-method headings finds them only in the skill or history.
- A fresh session running the contact-discovery skill reaches every rule it needs.
- Independent review returns no findings.

### Outstanding Questions

- Resolved: the skill passed ~120 lines; the contacts record and readiness checklist moved to `references/contacts-record.md` and the telemetry fields to `references/telemetry.md`.

## Planning Contract

execution: knowledge-work

### Key Technical Decisions

- KTD1. Inventory before editing: number every sentence/bullet of `rules/sales-plan.md` from "Business-contact coverage" to the end and tag it keep / policy / compliance / skill / collateral / lane / log / delete. Governs R9.
- KTD2. Edit destinations first, then delete from the sales plan in the same task, so no double copy survives the run. Governs R4, R5.
- KTD3. Keep `SKILL.md` as one file unless it passes ~120 lines of method; then move the `contacts.md` record and readiness checklist to `.claude/skills/contact-discovery/references/contacts-record.md`. Resolves the deferred question.
- KTD4. Backups of `sales-plan.md`, `lane.md` and the decision log go to `%TEMP%` before edits (Drive has no git).

### Implementation Units

#### U1. Clause inventory
- **Status:** done (inventory kept outside git, in `%TEMP%`).
- **Goal:** tagged inventory of the moved range in `%TEMP%\sales-plan-inventory.md`. **Covers:** R9.

#### U2. Rewrite destinations
- **Status:** done; both skills later rewritten per skill-creator guidance with `references/` files.
- **Files:** contact-discovery `SKILL.md` (+ optional reference file), collateral-prep `SKILL.md` (only missing method), `lanes/bca-contractors/lane.md`, `evidence/decision-log.md`. **Covers:** R4, R5, R6, R7.
- **Approach:** skill Inputs read sales-plan "Contact research policy" and "Outreach compliance" plus lane.md; merge measurement into Telemetry/step 8; replace hard-coded datasets with "lane.md open datasets".

#### U3. Rewrite the sales plan
- **Status:** done (workspace, outside git).
- **Files:** `rules/sales-plan.md`. **Covers:** R1, R2, R3, R7.
- **Approach:** delete moved text; add the two short sections; remove Stage 7 status/closeout and dated attributions.

#### U4. Repoint references
- **Status:** done (repo here; workspace edits outside git).
- **Files:** repo `docs/plans/*.md`, `docs/setup.md`, `docs/architecture.md`, `STRATEGY.md` (if present), collateral-prep `SKILL.md`; workspace `CLAUDE.md`, `rules/business-model.md`, `rules/messaging.md`, `evidence/dnc-b2b/README.md`. **Covers:** R8.

#### U5. Verify and review loop
- **Status:** split reviewed in three rounds, all green on 22 Oct 2026; PR review loop on anon0704/php-new-line#10 in progress.
- **Verification:** every inventory row has a landed destination or deletion reason; grep old headings across both homes; independent reviewer(s) re-run after each fix round until no findings. **Covers:** R9, Success Criteria.
