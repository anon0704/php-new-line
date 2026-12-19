# Repository rules

Shared rules for every agent come from the user-level AGENTS.md deployed from `ai-engineering-governance` (installed as `~/.codex/AGENTS.md`, and imported by `~/.claude/CLAUDE.md`). This file holds only this repository's own rules.

- **Purpose:** the PHP Outreach Engine: skills and scripts that prepare researched, reviewed outreach for PHP's accounting service for local owner-led businesses. Shared with PHP's IT team.
- **Repository kind:** project (see "Repository kinds" in the shared rules).
- **Owning organisation:** PHP (Paul Hype Page), using PHP's own brand. Built and run for PHP by its sales and marketing provider.
- **Canonical remote:** https://github.com/anon0704/php-new-line (private)
- **Test command:** see [docs/setup.md](docs/setup.md#checking-your-setup-and-your-changes). Run the local gate (`Invoke-LocalCI.ps1`) before every push; it is the only CI gate.
- **Repository-specific constraints:**
  - Two homes. The engine (skills, scripts, plans, docs) lives in this repo. Each business has one project folder (any folder the user chooses) holding its `rules/`, `collateral/`, `lanes/`, `evidence/` and `working/`. Every workspace path resolves from `WORKSPACE_DIR` and the business's brand guide is found at `BRAND_DIR`, both set per user machine in the user's own `~/.claude/settings.json` (see `docs/setup.md`); no skill or doc hard-codes a folder path. Cite the workspace's documents; never copy their substance here.
  - Besides its sales-session `CLAUDE.md`, the workspace holds no agent-instruction files; engine instructions live only in this repo.
  - Before any outreach, pitch or collateral work, read `rules/messaging.md` sections: Internal persuasion definitions, Mandatory persuasion method for targeted outreach, One prospect selling case before channel drafts, Inputs and creative development for each collateral, Compressed accounting-and-AI solution language, Immediate scope: first-contact outputs per prospect, and Sales posture and unnecessary qualifiers; and the running lane's `lane.md`. Pass them to downstream skills and agents.
  - Collateral is made, and a prospect pack is checked complete, only by the production method and pack check in `.claude/skills/collateral-prep/SKILL.md`.
  - Lanes share every workflow stage and differ only by `lane.md` and their lead source. Each lane has one runner at a time, and only the agent writes the lane's CSVs. See `docs/architecture.md`; its Organising principles decide any structure question.
  - Never commit prospect or personal data, client names, contracts, fees, bank or payment details. See README "Safety".
  - Outreach sends on an audit basis: the outreach-send skill and its scripts send within the legal daily cap and log every send; the owner audits the logs and can stop sending at any time. Nothing is sent unapproved: a chain run approves A and B+ hook-arm items itself after the independent review; B- items need the owner to name them. Nothing buys without a named human approval; a prospect reply goes out by itself once both reply-draft reviewers approve its exact wording, and the owner sees it afterwards.
  - Every figure carries its source or is marked as an estimate.
  - `docs/firm/ABOUT-FIRM.md` is a stamped copy of `anon0704/php-layer`; refresh it from there, never edit it here.
- **Cross-model review:** uses the machine-level Codex rotation wrapper and the cross-model review gate in the shared rules; this repository adds no review setup of its own. A skipped review is recorded, not silent.

## Working rules

The owner's standing rules, read every session. When she states a new one, add it here as one line (edit the existing line if one covers it); never save it to memory.

- Any skill change goes through the skill-creator skill for good skill structure and practice only; no scoring or benchmarking.
- Review-and-fix loops run only on blockers, then one simplification pass.
- Reject unnecessary complexity.
- Every engine change gets two independent reviewers each review round: one checks that lane-specific content sits only in `lane.md`, the other that each engine (prospects, contacts, collateral, sending) stays within its own job.
- Fixes replace or remove existing text; never add explanatory prose. Word and line counts against `main` hold or fall.
- Before creating a new governance doc, folder or organisation structure, get an independent system architect and software engineer to recommend a lean minimal setup.
- Maximise token efficiency: Haiku or Sonnet agents at the lowest acceptable effort without compromising quality.
- Sending is autonomous by default: only B- hook-arm items wait for the owner's review. Missed sends are caught up the same day; the send watcher and the reply desk's repair run fix what stops sends or replies and merge once every review passes, without asking; the owner hears the problem and the fix together, or at once when only they can fix it.
- The conversation comes first, then the rules: write every message from what its reader has seen, agreed to and still waits for, never from our talk behind the scenes; a notice pairs all they wrote with the answer to exactly that.
- A WhatsApp reply that lands within 20 seconds of our message is an automatic reply, whatever it says, unless it asks us to stop or a person there has already written; never count it as interest or answer it.
- Claude in Chrome: use one tab per task, reuse it, and close every tab you opened before you finish; never leave unused tabs open.
