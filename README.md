# php-new-line: PHP Outreach Engine

An agent-assisted outreach system for Paul Hype Page's accounting service for local Singapore owner-led businesses. It turns a lead from a lane's lead source into a researched prospect, its contact routes and a reviewed first-contact pack, then sends the approved items.

**Status: work in progress.** Only approved items are sent: a chain run approves A and B+ hook-arm items itself after an independent review, and B- items wait for the owner. Sends stay within the legal daily cap and are logged.

| # | Component | Form | Status |
|---|---|---|---|
| 1 | Collateral preparation | skill: [collateral-prep](.claude/skills/collateral-prep/SKILL.md) | Built |
| 2 | Contact discovery (email, phone, LinkedIn) | skill: [contact-discovery](.claude/skills/contact-discovery/SKILL.md) | Built |
| 3 | Prospect collection, ranking and control log | skill: [prospect-engine](.claude/skills/prospect-engine/SKILL.md) + [scripts/prospect-engine](scripts/prospect-engine) | Built |
| 4 | Sending | skill: [outreach-send](.claude/skills/outreach-send/SKILL.md) + [scripts/outreach-send](scripts/outreach-send) | Built |
| 5 | Run the whole first-contact chain for one batch, stopping only for the owner's B- review | skill: [chain-run](.claude/skills/chain-run/SKILL.md) + [scripts/chain](scripts/chain) | Built |
| 2, 4 | LinkedIn Sales Navigator operator for contact discovery and sending | skill: [sales-navigator](.claude/skills/sales-navigator/SKILL.md) | Built |
| 6 | WhatsApp replies recorded and classified, each human one posted with a chase draft | [scripts/reply-desk](scripts/reply-desk) | Built |

Claude Code is the supported agent. The engine runs on a Windows PC (PowerShell 7, Task Scheduler, Docker, Claude in Chrome), not on GitHub.

## Start here

- **Set up or run the engine:** [docs/setup.md](docs/setup.md), then [docs/data-boundary.md](docs/data-boundary.md) for what lives here and what lives in the business workspace.
- **Check a change:** run the tests and the local gate as described in [docs/setup.md](docs/setup.md#checking-your-setup-and-your-changes); [run-php-new-line](.claude/skills/run-php-new-line/SKILL.md) audits the docs.
- **Trial a new hire's deployment:** [docs/handover-trial.md](docs/handover-trial.md).
- **Understand or change the engine:** [docs/architecture.md](docs/architecture.md) for how the engine, lanes and workspace fit together, and [docs/plans/engine-implementation-plan.md](docs/plans/engine-implementation-plan.md) for build order and status. [STRATEGY.md](STRATEGY.md) says why the engine exists.

Business rules (business model, sales plan, messaging) are in each business's project folder (`WORKSPACE_DIR`) under `rules/`; the skills read them from there.
