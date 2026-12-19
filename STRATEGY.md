---
name: PHP Outreach Engine
last_updated: 2026-12-19
---

# PHP Outreach Engine Strategy

The business strategy this engine serves lives in the business workspace and is not repeated here: `rules/business-model.md` (start at "Now"), `rules/sales-plan.md` and `rules/messaging.md`. This document carries only the engine's direction.

## Purpose

Paul Hype Page has served overseas founders for nearly 20 years and wants to reach local Singapore owner-led businesses, a market its earlier attempts did not win. The crux is getting meetings with owners who already have an accountant or staff: every first contact has to be researched and persuasive for that one company, which is slow to do by hand.

## Positioning

An agent-assisted pipeline that does the per-prospect research and writing well, at volume, with every message reviewed before it goes. Quality of the individual pitch comes before automation; sends go out on an audit basis.

## Users

**Primary:** The user (business development) is hiring the engine to turn a lead from a lane's lead source into a researched, ready-to-approve outreach pack fast enough to hit PHP's meeting targets.

**Secondary:** PHP's IT team - they are hiring it to understand, host, maintain and eventually run PHP's outreach themselves.

## Boundaries

- Nothing is sent unapproved; A and B+ items are approved by the independent review, B- items by the owner. A reply goes once two reviewers approve its exact wording, within what `rules/messaging.md` says a reply may answer; anything else waits for the owner. No purchases without a named human approval.
- No prospect or personal data in git; it stays in the workspace (PDPA).
- No business or messaging rules restated here; the workspace `rules/` documents are the single source and skills cite them.
- Not a software product for sale, and not sold as an AI company.

_Resist a change when:_ it trades the quality of one prospect's pitch for volume, or copies a workspace decision into the repo.

## Key metrics

- **Held qualifying meetings** - meetings with PHP and a buyer who can decide; target and counting rule in `rules/sales-plan.md`; counted per lane, with a projection against target, in each lane's `control-log.md` (prospect engine).
- **Prospects made send-ready per week** - packs passing the pre-send check; recorded in each prospect's `workings.md` in the workspace.
- **Human time per pack** - minutes of human intervention per finished pack; recorded in component test reports.
- **Reachable-contact rate** - share of prospects with at least one Singapore mobile number (8xxx/9xxx) tied to the company or a related person; from `contacts.md` per prospect.

## Tracks

### Engine components

Build components 1-5 one at a time to an accepted v1 (6 only if commissioned), in the order set in `docs/plans/engine-implementation-plan.md`.

_Why it serves the approach:_ each component is useful alone, so outreach is never blocked on the whole system.

### Handover readiness

Keep the repo understandable and runnable by PHP's IT team: architecture, data boundary, setup guide, tests.

_Why it serves the approach:_ PHP must be able to own the engine, not depend on one person.
