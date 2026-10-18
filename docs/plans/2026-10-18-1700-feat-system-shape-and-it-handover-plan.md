---
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
status: requirements-only
date: 2026-10-18
---

# System shape and IT handover for the PHP outreach system

## Goal Capsule

Make `anon0704/php-new-line` the one standalone repository PHP's IT team receives. It must explain the outreach system, hold its engine (skills and scripts), and grow in stages until IT can understand and review it, then host and maintain it, then run it themselves. Letitia keeps working in it too. Business decisions and prospect data stay on Google Drive, each document in exactly one home with a signboard in the other.

## Product Contract

### Decisions (Letitia, 18 Oct 2026)

- D1. One repo for IT: `php-new-line` (unarchived 18 Oct). No new repo. `php-layer` remains PHP's organisation repo; IT is not given it.
- D2. Handover grows in stages: A now (understand/review: clean repo, strategy, v1 collateral skill); B per engine as each reaches v1 (host/maintain); C all engines plus a run-everything skill, setup guide and test run (use themselves).
- D3. Share with IT now, after cleanup, labelled work in progress.
- D4. Single source of truth: every document has one home, repo or Drive; the other holds a short pointer only.
- D5. IT may see the whole Drive project folder, including `prospects/`. Marleti's fee, payment and term details must not be visible; KPI targets may be. Done 18 Oct: moved to Marleti's owner-only contract task folder.
- D6. Placement follows the independent engineer/architect/solutions review, with these resolutions: `final/messaging.md` stays on Drive and skills cite it; superseded repo docs are preserved under a history tag, not merged to `main`; firm facts are a small copy stamped with its php-layer source commit, since IT does not get php-layer.

### System shape

- R1. Judgment work is a skill (`skills/<component>/SKILL.md`): collateral prep, contact discovery, prospect ranking, sending preparation. Mechanical work is a script the skills call (`scripts/`): address verification, job-portal collection, list maintenance, rendering, sending.
- R2. One top-level run skill chains the components in runtime order: identify prospect → contacts and context → collateral → human approval → authorised send → human response handoff. Build order stays as in `docs/plans/engine-implementation-plan.md`.
- R3. Nothing sends without a named human approval per send.

### Placement

| Repo | Drive (project folder) |
|---|---|
| Skills built from `prospect-collateral-brief.md` and `prospect-contact-brief.md` (the Drive files become pointers) | `final/business-model.md`, `final/sales-plan.md`, `final/messaging.md`, `final/materials/`, brand guide |
| Engine plan and contact-discovery plan (`docs/plans/`) | `evidence/`, research and drafts in `working/`, `archive/` |
| Job-ad scripts and render tools | `prospects/` (personal data; never in git, configured by path) |
| README, STRATEGY.md (short, points to Drive finals), architecture, data boundary, setup guide | |

### Engineer onboarding

README → STRATEGY.md → architecture → data boundary → Drive `final/` (Now section, messaging, sales plan) → one finished prospect pack as a worked example → engine plan for current status → run CI and one render locally.

### Success criteria

- An engineer can say what the system does, what is built and what is not, from the repo alone in under an hour.
- No document's substance exists in both places; no fee or payment term is visible in the repo or project folder.
- No personal data in git; CI scans for secrets and personal data.

### Scope boundaries

- Not in this work: building components 2–6, choosing hosts, scheduling or a controller.
- Deferred: moving sales-plan operating rules into the repo (revisit after contact engine v1).

### Outstanding

- Cleanup tasks: preserve old branches under a history tag; replace STRATEGY.md via `ce-strategy`; rewrite README and AGENTS.md (drop TanToo/"no name" claims that conflict with Drive finals); move briefs and plans with signboards; add architecture, data-boundary and setup pages; merge stamped ABOUT-FIRM copy.
