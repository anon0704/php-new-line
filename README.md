# php-new-line: PHP Outreach Engine

An agent-assisted outreach system for Paul Hype Page's accounting service for local Singapore owner-led businesses. It turns a job ad into a researched prospect, verified contacts and a reviewed first-contact pack, ready for a human to approve and send.

**Status: work in progress.** Only component 1 is an accepted v1. Nothing here sends anything automatically.

| # | Component | Form | Status |
|---|---|---|---|
| 1 | Collateral preparation | skill: [skills/collateral-prep](skills/collateral-prep/SKILL.md) | Accepted v1 |
| 2 | Contact discovery (email, phone, LinkedIn) | skill: [skills/contact-discovery](skills/contact-discovery/SKILL.md), verifier scripts to come | In testing |
| 3 | Prospect collection and ranking | skill + scripts ([scripts/job-ads](scripts/job-ads) is an early research script) | Not built |
| 4 | Sending (with human approval) | script + skill | Not built |
| 5 | Run-everything wrapper and release | skill chaining 1–4 | Deferred until 1–4 are v1 |
| 6 | Responses and follow-up | later | Not scoped |

## Start here

1. [STRATEGY.md](STRATEGY.md): why the engine exists and what it optimises.
2. [docs/architecture.md](docs/architecture.md): how the components chain and what each hands to the next.
3. [docs/data-boundary.md](docs/data-boundary.md): what lives here and what stays on Google Drive.
4. [docs/setup.md](docs/setup.md): getting it running on your machine.
5. [docs/plans/engine-implementation-plan.md](docs/plans/engine-implementation-plan.md): build order and current status.

Business rules (strategy, sales plan, messaging) are on Google Drive, not here; the skills read them from there.

Earlier research and the first Eric presentation are kept under the git tags `history/pre-cleanup-2026-10-18` and `history/research-and-eric-pack`. They are superseded by the Drive final documents.
