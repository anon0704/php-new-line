# Data boundary: repo vs business workspace

Every document has exactly one home. The other place cites it and never copies its substance.

The business workspace is one project folder per business, which can be any folder the user chooses (local, Google Drive or OneDrive), reached through `WORKSPACE_DIR`. The business's brand guide stays in its own folder, reached through `BRAND_DIR`. Both are set per machine (see [setup.md](setup.md)); no skill or doc here names a folder path.

| Lives in this repo (the engine) | Lives in the business workspace |
|---|---|
| Skills (`.claude/skills/`) | `rules/`: approved business model, sales plan, messaging |
| Scripts (`scripts/`) | `collateral/`: approved reusable channel templates (the brand guide is found at `BRAND_DIR`) |
| Engineering plans (`docs/plans/`) | `lanes/<lane>/`: `lane.md`, `prospects.csv`, `approvals.csv`, `reports/`, the prospect engine's log, evidence, match answers, unresolved ads, control log and `raw/` downloads, and every prospect folder, contact and pack |
| README, STRATEGY, architecture, setup | `evidence/`: sources and data that rules and prospects cite, including research that names prospects or people |
| Engine research without personal or prospect data (`docs/research/`) | `working/`: drafts awaiting approval |
| Stamped firm-facts copy (`docs/firm/`) | `README.md`: how to work a lane |

## Never in git

- Prospect, contact or other personal data (PDPA). The prospect engine's ACRA cache sits on the local machine (`%LOCALAPPDATA%/prospect-engine/`), outside git and the workspace. Test fixtures are invented. Scripts take the lane or prospect folder as a path argument, resolved from `WORKSPACE_DIR`; output is written to the workspace.
- Contracts, fees, payment or bank details.
- API keys, passwords, tokens; they stay in the user settings file (`~/.claude/settings.json`), never in the repository.
