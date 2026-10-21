# Data boundary: repo vs business workspace

Every document has exactly one home. The other place cites it and never copies its substance.

The business workspace is one Google Drive folder per business, reached through `WORKSPACE_DIR` (see [setup.md](setup.md)). No skill or doc here names a Drive path.

| Lives in this repo (the engine) | Lives in the business workspace |
|---|---|
| Skills (`.claude/skills/`) | `rules/`: approved business model, sales plan, messaging |
| Scripts (`scripts/`, one folder per source under `scripts/sources/`) | `collateral/`: approved reusable channel templates; the brand guide is the shared marketing one that `rules/messaging.md` names |
| Engineering plans (`docs/plans/`) | `lanes/<lane>/`: `lane.md`, `prospects.csv`, `approvals.csv`, `reports/`, and every prospect folder, contact and pack |
| README, STRATEGY, architecture, setup | `evidence/`: sources and data that rules and prospects cite, including research that names prospects or people |
| Engine research without personal or prospect data (`docs/research/`) | `working/`: drafts awaiting approval |
| Stamped firm-facts copy (`docs/firm/`) | `README.md`: how a sales user works a lane |

## Never in git

- Prospect, contact or other personal data (PDPA). Scripts take the lane or prospect folder as a path argument, resolved from `WORKSPACE_DIR`; output is written to the workspace.
- Contracts, fees, payment or bank details.
- API keys, passwords, tokens; use a local `.env` (ignored) based on `config/example.env` once scripts need it.
