# Data boundary: repo vs Google Drive

Every document has exactly one home. The other place holds only a short signboard pointing to it.

Drive project folder: `M:/My Drive/01_CLIENTS/PAUL HYPE PAGE MANAGEMENT SERVICES PTE. LTD/05_MARKETING/accounting-workflow-consulting-local-smes/` (called `<drive>` below).

| Lives in this repo | Lives on Drive |
|---|---|
| Skills (`skills/`), built from the former Drive briefs | `<drive>/final/business-model.md`, `sales-plan.md`, `messaging.md`: business rules the skills read |
| Scripts (`scripts/`) | `<drive>/final/materials/` and the brand guide `05_MARKETING/final/brand/` |
| Engineering plans (`docs/plans/`) | `<drive>/evidence/`: sources and data (e.g. `job-ad-data/summary.json`) |
| README, STRATEGY, architecture, setup | `<drive>/working/`: research and drafts; `<drive>/archive/`: history |
| Stamped firm-facts copy (`docs/firm/`) | `<drive>/prospects/`: every prospect folder, contact and pack |

## Never in git

- Prospect, contact or other personal data (PDPA). Scripts take the prospect folder as a path argument or `PROSPECTS_DIR`; output is written to Drive.
- Contracts, fees, payment or bank details.
- API keys, passwords, tokens; use a local `.env` (ignored) based on `config/example.env` once scripts need it.
