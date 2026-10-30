---
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
status: requirements
date: 2026-10-30
---

# Prospect qualification gate

## Goal Capsule

Only qualified prospects leave the prospect engine. A pick the engine doubts is rejected and replaced before any folder is made, so contact discovery, collateral and sending never work on it.

## Product Contract

**Problem.** In chain runs, picks the agents already judge unfit (education bodies, duplicates) still reach contacts, collateral and sending, and the owner rejects the whole pack. Today the only rejection is "not owner-led"; other doubts and "same company?" questions do not stop a pick.

**Requirements**

- R1. Reject on doubt: any pick the engine judges unqualified or doubtful is set `not-qualified` with its reason, never confirmed.
- R2. Replace: each rejected pick is replaced by the next-ranked candidate, rechecked the same way, until the requested count is met or candidates run out.
- R3. Duplicates are an engine rule for every lane: a pick that likely matches an existing company row is rejected, not parked as a "same company?" question.
- R4. All other qualification rules, including "owner-led" and sector exclusions such as education, live in each lane's `lane.md`, so future products set their own. The engine reads them; it holds none of them.
- R5. Folders are created only for picks that passed. Contact discovery, collateral and sending receive only those.
- R6. The pick report lists every rejection with its reason, so the owner can audit and reverse one.

**Success.** A chain run produces no pack for a prospect that fails the lane's rules or duplicates an existing company; the batch still reaches its count when candidates allow.

**Scope boundaries.** No change to contact discovery, collateral or sending. The digital presence score stays a signal, not a rule.

**Constraints.** Working rules in `AGENTS.md` apply: skill-creator for skill edits, two reviewers (lane content only in `lane.md`; engines in their own job), fixes replace text and word counts against `main` hold or fall.

**Open for planning.** Whether rejected picks are replaced today (check `Get-ChainBatch` after `not-qualified`); how "likely duplicate" is judged cheaply.
