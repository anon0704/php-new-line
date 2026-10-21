# Repository rules

Shared rules for every agent come from the user-level AGENTS.md deployed from `ai-engineering-governance` (installed as `~/.codex/AGENTS.md`, and imported by `~/.claude/CLAUDE.md`). This file holds only this repository's own rules.

- **Purpose:** the PHP Outreach Engine: skills and scripts that prepare researched, reviewed outreach for PHP's accounting service for local owner-led businesses. Shared with PHP's IT team.
- **Repository kind:** project (see "Repository kinds" in the shared rules).
- **Owning organisation:** PHP (Paul Hype Page), using PHP's own brand. Built and run by Letitia (Marleti) for PHP.
- **Canonical remote:** https://github.com/anon0704/php-new-line (private)
- **Test command:** none yet; scripts gain tests as components are built. Run the local gate (`Invoke-LocalCI.ps1`) before every push.
- **Repository-specific constraints:**
  - Two homes. The engine (skills, scripts, plans, docs) lives in this repo. Each business has one Drive workspace holding its `rules/`, `collateral/`, `lanes/`, `evidence/` and `working/`. Every workspace path resolves from `WORKSPACE_DIR`, set per user machine in the uncommitted `.claude/settings.local.json`; no skill or doc hard-codes a Drive path. Cite the workspace's documents; never copy their substance here.
  - The workspace holds no agent-instruction files; agents take their instructions from this repo.
  - Before any outreach, pitch or collateral work, read `rules/messaging.md` sections: Internal persuasion definitions, Mandatory persuasion method for targeted outreach, One prospect selling case before channel drafts, Inputs and creative development for each collateral, Approved default emphasis for job-portal pitches, Compressed accounting-and-AI solution language, Immediate scope, and Sales posture. Pass them to downstream skills and agents.
  - Every collateral item (text, image, PDF, deck, script) is made in this order: (1) deep research on the channel and format, with each finding's evidence strength labelled; (2) `compound-engineering:ce-ideate`; (3) `compound-engineering:ce-brainstorm`; (4) `compound-engineering:ce-plan`; (5) `compound-engineering:ce-work` end to end; (6) looping reviews from sales, legal, business development and marketing until clean. One skill phase may cover several items if each gets its own section and treatment and an independent review follows. Later phases reference settled decisions and record only what is new. Write substantive Markdown and HTML with the file-write tool, not inside shell strings. Reuse proven brand assets and rendering commands, and check content fit at the intended size before polishing a PDF or image. If research tooling cannot run, list sources by hand with URL, access date, evidence strength and limits, and state what did not run.
  - Before calling a prospect pack complete, check its files against `rules/messaging.md` output and media requirements, `rules/sales-plan.md` research coverage and the production order above. Confirm the WhatsApp draft is cold first contact, the standalone purposeful image exists (or a named obstacle is recorded), and the job PDF follows PHP's company route. Record findings and unresolved items in the prospect's `workings.md`.
  - Lanes share every workflow stage and differ only by `lane.md` and their lead source. Each lane has one runner at a time, and only the agent writes the lane's CSVs. See `docs/architecture.md`.
  - Never commit prospect or personal data, client names, contracts, fees, bank or payment details. See `docs/data-boundary.md`.
  - Nothing sends, buys or replies without a named human approval for that action.
  - Every figure carries its source or is marked as an estimate.
  - `docs/firm/ABOUT-FIRM.md` is a stamped copy of `anon0704/php-layer`; refresh it from there, never edit it here.
- **Cross-model review:** uses the machine-level Codex rotation wrapper and the cross-model review gate in the shared rules; this repository adds no review setup of its own. A skipped review is recorded, not silent.
