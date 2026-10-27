---
title: Collateral prep description fix - Plan
type: fix
date: 2026-10-27
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Collateral prep description fix - Plan

## Goal Capsule

- **Objective:** anyone reading or triggering collateral prep sees that it starts from a prospect the prospect engine picked, not one it finds itself.
- **Means:** replace three lines in `.claude/skills/collateral-prep/SKILL.md` (KTD1).
- **Authority:** the Product Contract below, then the repository's `AGENTS.md`.
- **Stop if:** the edit would need any change beyond the three lines, or an existing eval case regresses.
- **Finishes and ships:** lfg opens the PR; the owner merges.

## Product Contract

### Summary

Replace the three lines in collateral prep that say it finds and verifies its own prospect.

### Problem Frame

The prospect engine (component 3) picks prospects. Collateral prep's step 2 body already starts from the prospect engine's folder and does no prospect search, but three lines still say the skill finds and verifies its own prospect.

### Requirements

- R1. `.claude/skills/collateral-prep/SKILL.md` description: replace the opener "Independently find and verify one prospect from a lane's lead source, research it, …" with wording that starts from a prospect the prospect engine picked. Keep the rest of the description (triggers, version, exclusions), including "even if they name no prospect": the skill still triggers and then asks for the prospect, as step 2 says.
- R2. The opening line "Independently identify one suitable prospect and produce …" is replaced the same way.
- R3. The step 2 heading "Identify and verify one prospect" becomes "Confirm the prospect". The step 2 body is unchanged.
- R4. Replace text only; add no explanatory prose. The skill version stays at 3 (wording fix, no behaviour change).

### Key Decisions

- **Remove the prospect-finding claim in three lines only.** Governs R1, R2, R3. (session-settled: user-directed — chosen over leaving it or rewriting step 2's body: the prospect engine picks prospects and step 2's body already says so.)
- **Replace, don't add; version stays 3.** Governs R4. (session-settled: user-directed — chosen over adding notes or bumping the version: wording fix with no behaviour change.)

### Blast radius (checked)

Only those three lines. No eval case, fixture, doc, or other skill depends on the wording (searched: evals/, docs/, README.md, AGENTS.md, other skills).

### Scope Boundaries

- Out of scope: the U9 rebuild of the 15 packs' emails (workspace work, run separately in this session).

## Planning Contract

- KTD1. **Edit the three lines in place.** Description opener, opening line, step 2 heading; no other file changes.
- KTD2. **Verify with skill-creator against the pre-edit snapshot.** Rerun the four existing collateral-prep eval cases on the edited skill and on a snapshot taken before the edit; add no case, because behaviour does not change. (session-settled: user-directed — chosen over skipping evals: every skill edit goes through skill-creator.)

Product Contract unchanged.

## Implementation Units

### U1. Replace the three lines

- **Goal:** the skill no longer claims to find its own prospect.
- **Requirements:** R1, R2, R3, R4.
- **Dependencies:** none.
- **Files:** `.claude/skills/collateral-prep/SKILL.md`; evals under `.claude/skills/collateral-prep/evals/` are rerun, not changed.
- **Approach:**
  1. Snapshot the skill folder before editing (KTD2).
  2. Replace the description opener (R1) and the opening line (R2) with wording that starts from a prospect the prospect engine picked.
  3. Rename the step 2 heading (R3).
- **Patterns to follow:** step 2's existing body ("Start from a prospect folder the prospect engine created …").
- **Test scenarios:**
  - `pack-check-email`, `pack-check-whatsapp-bca`, `pack-check-whatsapp-job-portal-intro` and `stops-without-contacts` pass on the edited skill at least as well as on the snapshot.
  - A text check finds no "Independently" or "Identify and verify" left in the skill.
- **Verification:** the diff touches only those three lines; evals show no regression.

## Verification Contract

| Gate | How |
|---|---|
| Skill evals | skill-creator run of the four cases, edited skill vs pre-edit snapshot (KTD2) |
| Standing reviewers | lane vs general; engine boundaries; blockers only |
| Local CI | `pwsh -NoProfile -File <governance-repo>/scripts/Invoke-LocalCI.ps1 -Repo <worktree>` |

## Definition of Done

- U1's verification holds, both standing reviewers report no blockers, local CI is green, and no snapshot or eval workspace files are left in the repo.
