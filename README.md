# php-new-line: PHP Outreach Engine

An agent-assisted outreach system for Paul Hype Page's accounting service for local Singapore owner-led businesses. It turns a lead from a lane's lead source into a researched prospect, its contact routes and a reviewed first-contact pack, then sends the approved items.

**Status: work in progress.** Only approved items are sent, within the legal daily cap, and every send is logged.

| # | Component | Form | Status |
|---|---|---|---|
| 1 | Collateral preparation | skill: [collateral-prep](.claude/skills/collateral-prep/SKILL.md) | Built |
| 2 | Contact discovery (email, phone, LinkedIn) | skill: [contact-discovery](.claude/skills/contact-discovery/SKILL.md) | Built |
| 3 | Prospect collection, ranking and control log | skill: [prospect-engine](.claude/skills/prospect-engine/SKILL.md) + [scripts/prospect-engine](scripts/prospect-engine) | Built |
| 4 | Sending | skill: [outreach-send](.claude/skills/outreach-send/SKILL.md) + [scripts/outreach-send](scripts/outreach-send) | Built |
| 5 | Run the whole first-contact chain for one batch, stopping only for the owner's B- review | skill: [chain-run](.claude/skills/chain-run/SKILL.md) + [scripts/chain](scripts/chain) | Built |
| 2, 4 | LinkedIn Sales Navigator operator for contact discovery and sending | skill: [sales-navigator](.claude/skills/sales-navigator/SKILL.md) | Built |
| 6 | WhatsApp replies recorded and classified; each human one drafted, reviewed and posted by the reply-draft skill, sent on the owner's yes | [scripts/reply-desk](scripts/reply-desk), [reply-draft](.claude/skills/reply-draft/SKILL.md) | Built |

Claude Code is the supported agent. The engine runs on a Windows PC (PowerShell 7, Task Scheduler, Docker, Claude in Chrome), not on GitHub.

## Start here

- **Set up or run the engine:** [docs/setup.md](docs/setup.md), then [docs/data-boundary.md](docs/data-boundary.md) for what lives here and what lives in the business workspace.
- **Check a change:** [docs/setup.md](docs/setup.md#checking-your-setup-and-your-changes).
- **Hand the engine to another team:** [docs/handover-trial.md](docs/handover-trial.md).
- **Understand or change the engine:** [docs/architecture.md](docs/architecture.md) for how the engine, lanes and workspace fit together, and [docs/plans/engine-implementation-plan.md](docs/plans/engine-implementation-plan.md) for build order and status. [STRATEGY.md](STRATEGY.md) says why the engine exists.

Business rules (business model, sales plan, messaging) are in each business's project folder (`WORKSPACE_DIR`) under `rules/`; the skills read them from there.
