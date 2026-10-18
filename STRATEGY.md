---
name: PHP Outreach Engine
last_updated: 2026-10-18
---

# PHP Outreach Engine Strategy

The business strategy this engine serves lives on Google Drive and is not repeated here: `final/business-model.md` (start at "Now"), `final/sales-plan.md` and `final/messaging.md` in the PHP project folder `05_MARKETING/accounting-workflow-consulting-local-smes/`. This document carries only the engine's direction.

## Purpose

Paul Hype Page has served overseas founders for nearly 20 years and wants to reach local Singapore owner-led businesses, a market its earlier attempts did not win. The crux is getting meetings with owners who already have an accountant or staff: every first contact has to be researched and persuasive for that one company, which is slow to do by hand.

## Positioning

An agent-assisted pipeline that does the per-prospect research and writing well, at volume, while a human approves every send. Quality of the individual pitch comes before automation; nothing is sent automatically.

## Users

**Primary:** Letitia (Marleti, business development) - she is hiring the engine to turn a job ad into a researched, ready-to-approve outreach pack fast enough to hit PHP's meeting targets.

**Secondary:** PHP's IT team - they are hiring it to understand, host, maintain and eventually run PHP's outreach themselves.

## Boundaries

- No automatic sending, purchases or replies; a named human approves each send.
- No prospect or personal data in git; it stays on Drive (PDPA).
- No business or messaging rules restated here; the Drive finals are the single source and skills cite them.
- Not a software product for sale, and not sold as an AI company.

_Resist a change when:_ it trades the quality of one prospect's pitch for volume, or copies a Drive decision into the repo.

## Key metrics

- **Held qualifying meetings** - meetings with PHP and a buyer who can decide; target and counting rule in `final/sales-plan.md`.
- **Prospects made send-ready per week** - packs passing the pre-send check; recorded in each prospect's workings on Drive.
- **Human time per pack** - minutes of human intervention per finished pack; recorded in component test reports.
- **Reachable-contact rate** - share of prospects with at least one verified channel; from `contacts.md` per prospect.

## Tracks

### Engine components

Build components 1-6 one at a time to an accepted v1, in the order set in `docs/plans/engine-implementation-plan.md`.

_Why it serves the approach:_ each component is useful alone, so outreach is never blocked on the whole system.

### Handover readiness

Keep the repo understandable and runnable by PHP's IT team: architecture, data boundary, setup guide, tests.

_Why it serves the approach:_ PHP must be able to own the engine, not depend on one person.
