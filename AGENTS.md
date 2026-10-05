# Repository rules

Shared rules for every agent come from the user-level AGENTS.md deployed from `ai-engineering-governance` (installed as `~/.codex/AGENTS.md`, and imported by `~/.claude/CLAUDE.md`). This file holds only this repository's own rules.

- **Purpose:** research, go-to-market work and partner-facing documents for a new monthly recurring-revenue service line. The line has no name yet. It is contracted through TanToo Pte. Ltd., with Paul Hype Page signing reports where a signature is needed.
- **Repository kind:** project (see "Repository kinds" in the shared rules).
- **Owning organisation:** PHP (Paul Hype Page). TanToo Pte. Ltd. is the contracting entity.
- **Canonical remote:** https://github.com/anon0704/php-new-line (private)
- **Test command:** none; the repository holds documents and one build script. Run the local gate before every push, passing the same command the CI workflow runs: `Invoke-LocalCI.ps1 -Repo <repo-path> -TestCommand "Write-Output 'No tests. This repository holds documents only.'"`. To rebuild the PDFs in `docs/eric/` after editing their Markdown, run `python tools/build_docs.py` (needs Microsoft Edge).
- **Repository-specific constraints:**
  - Do not give the line a name or a brand in any document until the owner does.
  - Never describe it as an AI company or an AI product. Automation is how the work gets done, not what is sold.
  - Never commit client names, bank or PayNow details, or the firm's internal price sheet file. That file, in the owner's Downloads folder, holds bank details and stays out of this repository. Individual published prices may be quoted where a document needs them.
  - Every figure in a document carries its source, or is marked as an estimate with the working shown. A claim about what a buyer will pay is a guess until a buyer has paid.
  - Firm facts are copied from `anon0704/php-layer` (`ABOUT-FIRM.md`), not read from it at run time.
  - Documents written for Eric use short bullet points, plain words and one idea a line, with the evidence in a separate pack.
- **Cross-model review:** uses the machine-level Codex rotation wrapper and the cross-model review gate in the shared rules; this repository adds no review setup of its own. A skipped review is recorded, not silent.
