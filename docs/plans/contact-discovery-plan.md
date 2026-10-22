---
execution: knowledge-work
---

# Contact discovery: component 2 plan

Sub-plan of [engine-implementation-plan.md](engine-implementation-plan.md) (component 2).

## Read first

- Success definition and limits: `rules/sales-plan.md` in the workspace, Contact research policy and Outreach compliance. Method: `.claude/skills/contact-discovery/SKILL.md`. This plan never restates them.
- Reusable task: [../../.claude/skills/contact-discovery/SKILL.md](../../.claude/skills/contact-discovery/SKILL.md).
- Tool research (background only): `evidence/contact-discovery-research.md` in the workspace.
- Input: the prospect folder the prospect engine (component 3) creates for each kept pick. Contact discovery records its result in `contacts.md` and does not change the prospect's status.

## Goal

Singapore mobile numbers (8xxx xxxx / 9xxx xxxx) tied to the prospect company or a related person, found per prospect. Emails and LinkedIn are secondary. No verification step; published/inferred labels only.

## Decisions (the operator, 21 Oct)

- Search is fuzzy and keyword-led, not limited to exact name/UEN.
- No email verification (SMTP, hosted verifiers). Email inference stays, labelled inferred.
- Paid data only as a fixed-cost subscription that scales to any volume. No per-lookup, per-credit or per-extract buying (so no BizFile extracts).
- Check Chrome connection and LinkedIn login before each round.
- Check the DNC Registry before any WhatsApp/SMS marketing message.

## Evidence so far

The two instrumented rounds (18 Oct) added 0 new routes; both lost LinkedIn and SMTP access. Rounds C and D (21–22 Oct) followed; their results are in each prospect's `contact-handoff.md` and workings Telemetry. Most productive sources: supplier/partner directories, RecordOwl People tab (the only mobiles found), logged-in LinkedIn. Per-prospect detail lives in each prospect folder's `contacts.md` and `contact-handoff.md` in the workspace.

## Workstreams

| # | Work | Output | Status |
|---|---|---|---|
| A | Mobile-source research (done 21 Oct): `evidence/mobile-source-research.md` in the workspace. Only BCA contractor open data was measured (~42% show 8/9); websites, Google Maps and Facebook are likeliest but untested; chambers, ACRA aggregators and marketplaces yield ~nothing | Top sources folded into the contact-discovery skill; next tests listed in the research file | Done; sector sampling, Google Maps and real-Google query tests remain (deferred with optimisation until the chain is built) |
| B | Real-browser access for masked fields: Claude in Chrome (reuses the logged-in Chrome). Headless Playwright tested 21 Oct: blocked by Cloudflare on SGPBusiness, so not adopted | Tooling prerequisites: listed in `docs/setup.md` | Done |
| C | Test round on one prospect using the updated SKILL.md, then assess | `contact-handoff.md` for that prospect; owner assessment | Done |
| E | Later, not now: email probe check (self-hosted Reacher on a separate rented server, never the engine machine) to label inferred emails deliverable / unknown. Deferred 22 Oct by the operator; passive checks are used meanwhile | Decision on host and setup by PHP IT | Deferred |
| D | Round D (a workflow the operator is satisfied with) run; the multi-prospect benchmark is deferred until the chain is built (engine plan, component 2); the operator accepted contact-discovery as version 1 on 22 Oct 2026 | Accepted assisted v1 with named limits; telemetry and a feedback handoff every run | Done. Optimisation deferred until the chain is built |

## Not claimed

No measured improvement, cost saving or coverage guarantee. Wrapper/integration stays with component 5.
