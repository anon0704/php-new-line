---
status: active
date: 2026-12-10
---

# Remove prospect scoring; gate picks on a live website

## Goal

The owner wants only prospects with a digital presence. The ranking points and the 0–4 digital presence score never enforced that and confused readers (an implementer read every prospect as equal weight). Remove both. The one rule left: a company is picked only when the website check confirms its own website is live.

## Requirements

- R1. Picks take qualified companies oldest `first_seen` first, then by key; a skipped company still goes last. No points, no `grade_order`, no `rank_reason`.
- R2. The website check confirms, for every new pick and every `NeedsWebsite` company, a live website that belongs to the company. It no longer looks for LinkedIn, Facebook or Instagram and writes no score.
- R3. A pick without a confirmed live website is set `not-qualified` through `-NoWebsiteKeys` ("no website") and replaced, as rejections already are.
- R4. The `digital` and `rank_reason` register columns go; new `identity.md` files drop "Digital presence" and "Why picked".
- R5. Lane settings drop `points` and `grade_order`; the workspace `lane.md` files and `rules/sales-plan.md` drop the ranking text.

## Kept on purpose

- The `rank <n>` reason on the `selected` log row: it is now the pick order, and the send list reads it from about 500 existing rows.
- The `grade` and `agency` columns: source facts. A recruitment agency no longer sorts after direct employers.
- The hook-arm rotation weights in `Register.psm1`: they belong to the send rotation of the hook test, not to prospect scoring.
- Existing prospect folders, and dated plans and ideation docs: records of what was true then.
- The 74 bca-contractors companies already past the pick with a website but a 0/4 score: the gate applies to new picks.

## Units

- U1. Scripts and tests: `Select-Prospects.ps1`, `Register.psm1`, `LaneSettings.psm1`; `tests/select`, `register`, `lane-settings`, `refresh`, `mcf`, `reply-desk`.
- U2. Skill: `prospect-engine/SKILL.md`, `references/telemetry.md`, evals and `make-fixture.ps1`; README step 1; `docs/architecture.md` lane settings list; open item 2 in `engine-implementation-plan.md`.
- U3. Workspace: both `lane.md` files and `rules/sales-plan.md` (owner's request of 10 Dec 2026).
