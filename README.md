# php-new-line: PHP Outreach Engine

An agent-assisted outreach system for Paul Hype Page's accounting service for local Singapore owner-led businesses. It turns a job ad into a researched prospect, verified contacts and a reviewed first-contact pack, ready for a human to approve and send.

**Status: work in progress.** Only component 1 is an accepted v1. Nothing here sends anything automatically.

| # | Component | Form | Status |
|---|---|---|---|
| 1 | Collateral preparation | skill: [collateral-prep](.claude/skills/collateral-prep/SKILL.md) | Accepted v1 |
| 2 | Contact discovery (email, phone, LinkedIn) | skill: [contact-discovery](.claude/skills/contact-discovery/SKILL.md), verifier scripts to come | In testing |
| 3 | Prospect collection and ranking | skill + scripts ([scripts/sources/job-portals](scripts/sources/job-portals) is an early research script) | Not built |
| 4 | Sending (with human approval) | script + skill | Not built |
| 5 | Run-everything wrapper and release | skill chaining 1–4 | Deferred until 1–4 are v1 |
| 6 | Responses and follow-up | later | Not scoped |

Claude Code is the supported agent.

## Start here

- **IT team:** [docs/setup.md](docs/setup.md) to set up a user, then [docs/data-boundary.md](docs/data-boundary.md) for what lives here and what lives in the business workspace.
- **Publisher:** [docs/architecture.md](docs/architecture.md) for how the engine, lanes and workspace fit together, and [docs/plans/engine-implementation-plan.md](docs/plans/engine-implementation-plan.md) for build order and status. [STRATEGY.md](STRATEGY.md) says why the engine exists.

Business rules (business model, sales plan, messaging) are in each business's Drive workspace under `rules/`; the skills read them from there.

Git history is this repo's archive; the tags `history/pre-cleanup-2026-10-18` and `history/research-and-eric-pack` mark the earlier research and the first Eric presentation.
