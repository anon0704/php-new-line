# Repository rules

Shared rules for every agent come from the user-level AGENTS.md deployed from `ai-engineering-governance` (installed as `~/.codex/AGENTS.md`, and imported by `~/.claude/CLAUDE.md`). This file holds only this repository's own rules.

- **Purpose:** the PHP Outreach Engine: skills and scripts that prepare researched, reviewed outreach for PHP's accounting service for local owner-led businesses. Shared with PHP's IT team.
- **Repository kind:** project (see "Repository kinds" in the shared rules).
- **Owning organisation:** PHP (Paul Hype Page), using PHP's own brand. Built and run by Letitia (Marleti) for PHP.
- **Canonical remote:** https://github.com/anon0704/php-new-line (private)
- **Test command:** none yet; scripts gain tests as components are built. Run the local gate (`Invoke-LocalCI.ps1`) before every push.
- **Repository-specific constraints:**
  - Single source of truth. Business model, sales plan, messaging rules, brand, evidence and prospects live on Google Drive in `M:/My Drive/01_CLIENTS/PAUL HYPE PAGE MANAGEMENT SERVICES PTE. LTD/05_MARKETING/accounting-workflow-consulting-local-smes/`. Cite them; never copy their substance here. Engine skills, scripts and engineering plans live here; the Drive holds only signboards for them.
  - Before any outreach, pitch or collateral work, read the Drive `final/messaging.md` sections named in the Drive project `AGENTS.md`.
  - Never commit prospect or personal data, client names, contracts, fees, bank or payment details. See `docs/data-boundary.md`.
  - Nothing sends, buys or replies without a named human approval for that action.
  - Every figure carries its source or is marked as an estimate.
  - `docs/firm/ABOUT-FIRM.md` is a stamped copy of `anon0704/php-layer`; refresh it from there, never edit it here.
- **Cross-model review:** uses the machine-level Codex rotation wrapper and the cross-model review gate in the shared rules; this repository adds no review setup of its own. A skipped review is recorded, not silent.
