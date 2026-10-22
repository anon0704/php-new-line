# php-new-line: PHP Outreach Engine

An agent-assisted outreach system for Paul Hype Page's accounting service for local Singapore owner-led businesses. It turns a job ad into a researched prospect, its contact routes and a reviewed first-contact pack, ready for a human to approve and send.

**Status: work in progress.** Component 1 is at version 2; components 2 and 3 are at version 1. Nothing here sends anything automatically.

| # | Component | Form | Status |
|---|---|---|---|
| 1 | Collateral preparation | skill: [collateral-prep](.claude/skills/collateral-prep/SKILL.md) | Version 2 |
| 2 | Contact discovery (email, phone, LinkedIn) | skill: [contact-discovery](.claude/skills/contact-discovery/SKILL.md) | Version 1 |
| 3 | Prospect collection, ranking and control log | skill: [prospect-engine](.claude/skills/prospect-engine/SKILL.md) + [scripts/prospect-engine](scripts/prospect-engine) | Version 1 built; first real run awaits owner approvals |
| 4 | Sending (with human approval) | script + skill | Not built |
| 5 | Run-everything wrapper and release | skill chaining 1–4 | Deferred until 1–4 are v1 |
| 6 | Responses and follow-up | later | Not scoped |

Claude Code is the supported agent.

## Start here

- **Set up or run the engine:** [docs/setup.md](docs/setup.md), then [docs/data-boundary.md](docs/data-boundary.md) for what lives here and what lives in the business workspace.
- **Understand or change the engine:** [docs/architecture.md](docs/architecture.md) for how the engine, lanes and workspace fit together, and [docs/plans/engine-implementation-plan.md](docs/plans/engine-implementation-plan.md) for build order and status. [STRATEGY.md](STRATEGY.md) says why the engine exists.

Business rules (business model, sales plan, messaging) are in each business's project folder (`WORKSPACE_DIR`) under `rules/`; the skills read them from there.
