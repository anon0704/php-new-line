# Community and practitioner insight: structuring a Claude Code-first business automation engine

Researched 2026-10-21. Labels: [OPINION] = one person's view; [ANECDOTE] = a reported experience; [ISSUE] = a GitHub issue report (a user's claim, not confirmed by a maintainer unless stated); [VENDOR] = Anthropic or a tool vendor's own guidance. The research budget was about 12 tool calls, so Reddit coverage is thin (see Gaps).

## 1. Repository structure with many skills, CLAUDE.md/AGENTS.md, and failure modes

### Takeaway
Practitioners agree on keeping CLAUDE.md/AGENTS.md short and putting procedures into skills that load progressively, with deterministic checks in scripts or hooks. The failure modes reported most often are: instructions being ignored, skills not triggering because descriptions are vague or get truncated when there are many skills, skills disappearing after compaction, and stale skill snapshots.

### Cited Findings
- [VENDOR] Progressive disclosure is the core design principle. Only the name and description are preloaded, SKILL.md loads when relevant, and linked files load on demand. Bundled scripts run without entering context. Anthropic engineering blog, 2025-10-16; on 2025-12-18 skills became an open standard. — [Anthropic](https://www.anthropic.com/engineering/equipping-agents-for-the-real-world-with-agent-skills)
- [OPINION, secondary blogs] Keep CLAUDE.md to broadly needed facts. Move multi-step procedures and area-specific guidance into skills or path-scoped rules, and point to docs instead of inlining them. A long CLAUDE.md "loads in full every session" and dilutes the content. — [MindStudio](https://www.mindstudio.ai/blog/context-rot-claude-code-skills-bloated-files); [lilting.ch](https://lilting.ch/en/articles/claude-code-best-practice-repo) (2026, quality mixed)
- [ANECDOTE] HN thread "Claude Code as a Daily Driver: Claude.md, Skills, Subagents, Plugins, and MCPs" (451 pts, 2026-05-27). The views below come from that thread.
  - rkuska: "The agents are erratic and very often skip these steps," so they put typecheck, tests and lint in scripts and pre-commit hooks. They also keep a VOCABULARY.md of shared terms. trick-or-treat disagreed that a vocabulary file is needed.
  - xenadu02: Claude often ignores explicit CLAUDE.md instructions. notgenerated: they still have to remind the agent of routine steps.
  - egorthinks: skills "doesn't always work as expected."
  - hootz: Claude-specific files lock the team into one vendor, so prefer AGENTS.md.
  - Uptrenda and chris_money202 called plugins and MCPs over-engineering. redhale disagreed, saying customising is normal.
  - sandrello said vendors push over-configuration.
  — [HN 48289950](https://news.ycombinator.com/item?id=48289950)
- [ANECDOTE, Reddit] All skill names are always kept, but descriptions share a budget of about 1% of the context window. With many skills, descriptions of the least-used skills get truncated or dropped and lose their trigger keywords, so check with /doctor. Broad or generic descriptions also shadow specific skills. Seen via a subreddit snapshot mirror dated 2026-07-03, not the original Reddit URL. — [snapshot](https://reddit.sentinel-team.org/posts/1uhzgtm/snapshots/2026-07-03T03%3A00%3A16.73148Z)
- [OPINION] Claude under-triggers skills far more than it over-triggers them, so put all "when to use" wording in the description. — [web-developpeur.com](https://www.web-developpeur.com/en/blog/skills-claude-code-patterns-officiels); [scottspence.com](https://scottspence.com/posts/claude-code-skills-dont-auto-activate) (one user forces skills with a UserPromptSubmit hook)
- [ISSUE] #82017 (2026-07-28, open): after auto-compaction the full skill list is not re-sent, so the model goes "routing-blind" to most skills. — [GitHub](https://github.com/anthropics/claude-code/issues/82017)
- [ISSUE] #90904 (2026-08-31, open): a typed slash command serves a stale SKILL.md snapshot, while the Skill tool reads the current file. #96064 (2026-09-22, open): settings shows the new skill version, but sessions receive the old files. — [90904](https://github.com/anthropics/claude-code/issues/90904); [96064](https://github.com/anthropics/claude-code/issues/96064)
- [ISSUE] #103776 (2026-10-20, open): a path-gated (`paths:`) skill becomes "Unknown skill" mid-session. #102589 (2026-10-15, open): a skill committed only on a branch is unavailable after EnterWorktree. — [103776](https://github.com/anthropics/claude-code/issues/103776); [102589](https://github.com/anthropics/claude-code/issues/102589)
- [ISSUE] #98898 (2026-10-02, open): a skill's `model:`/`effort:` frontmatter is ignored when Claude invokes the skill, and applied only on `/skill-name`. #103446: a model override persists after the turn ends. — [98898](https://github.com/anthropics/claude-code/issues/98898); [103446](https://github.com/anthropics/claude-code/issues/103446)

### Inferences
- A small number of well-described skills, plus scripts and hooks for anything that must happen, is safer than many overlapping skills or rules written only in prose.
- Path-gated and branch-only skills and per-skill model settings are currently fragile (October 2026). Do not make correctness depend on them.

### Gaps
- No quantified data on how many skills is "too many". The 1% description budget comes from a Reddit comment, not checked against the docs.
- The Daily Driver article URL could not be retrieved; only the comments were read.

## 2. Team rollout: plugins, marketplaces, dependencies, pinning, skills calling skills

### Takeaway
Plugin dependency handling is the main pain point in the issue tracker. Many open bugs report dependencies silently failing. Since v2.1.195, plugins declared in a project no longer auto-install, and there is no lockfile or pinning, which teams are asking for. Composing skills (a parent skill invoking children) is also only partly supported.

### Cited Findings
- [ISSUE] #73522 (2026-07-02, open, no maintainer reply): since v2.1.195, plugins in a checked-in `settings.json` (`enabledPlugins`/`extraKnownMarketplaces`) no longer auto-install. That breaks org marketplaces and CI. The issue proposes trusted marketplaces, a `claude plugin install` install-all command, and a lockfile pinned by commit. ondrejtucny (2026-07-20) called per-project version pinning "critical" (#63986). — [GitHub](https://github.com/anthropics/claude-code/issues/73522)
- [ISSUE] Dependency bugs:
  - #88663 (2026-08-21, open): `plugin update` does not resolve newly declared dependencies, though `install` does.
  - #99246 (2026-10-03, open): `plugin eval` never loads dependencies.
  - #77801 (2026-07-15, open) and #72925 (duplicate): dependencies never resolve with `--plugin-dir` or in the desktop app, which silently disables the whole plugin.
  - #80784 (2026-07-24, open): a `dependencies` field silently stops slash-command registration.
  - #87603: npm-distributed plugins lack node_modules (closed, not planned).
  - #49620: the cross-marketplace dependency allowlist is undocumented.
  — [88663](https://github.com/anthropics/claude-code/issues/88663), [99246](https://github.com/anthropics/claude-code/issues/99246), [77801](https://github.com/anthropics/claude-code/issues/77801), [80784](https://github.com/anthropics/claude-code/issues/80784), [87603](https://github.com/anthropics/claude-code/issues/87603), [49620](https://github.com/anthropics/claude-code/issues/49620)
- [ISSUE] Plugin-to-plugin dependencies were requested in #9444 (2025-10-12, 20 comments, closed as completed, so the feature shipped). Requests to declare and check system or runtime dependencies (Python, jq) were closed as not planned: #42812, #53726. Managed plugins' MCP server dependencies are not installed: #60130, not planned. — [9444](https://github.com/anthropics/claude-code/issues/9444), [53726](https://github.com/anthropics/claude-code/issues/53726), [60130](https://github.com/anthropics/claude-code/issues/60130)
- [ISSUE] #86763 (2026-08-14, open) asks to separate proactive invocation from delegated invocation, so a user-invoked parent skill can call child skills that Claude cannot invoke on its own. #95469 (2026-09-18, open): in stacked skills, a `disable-model-invocation` skill in position 2 or later is refused. — [86763](https://github.com/anthropics/claude-code/issues/86763); [95469](https://github.com/anthropics/claude-code/issues/95469)
- [VENDOR/secondary] Any git repo with `.claude-plugin/marketplace.json` is a marketplace, and private enterprise marketplaces exist. Docs warn that plugins can run arbitrary code with user privileges. — [rubinlake radar](https://rubinlake.com/en/technology-radar/developer-ai-and-delivery/claude-code-plugin-marketplace); [Claude docs](https://code.claude.com/docs/en/discover-plugins)
- [ANECDOTE] HN "Malicious skills targeting Claude Code and Moltbot users" (181 pts, 2026-01-30) is a supply-chain caution (title only; not read). — [HN 46827731](https://news.ycombinator.com/item?id=46827731)

### Inferences
- For a small team, project skills committed in the repo avoid the plugin dependency and auto-install gaps. Package as plugins in a private marketplace only when skills must be reused across repos, and then pin by commit by hand and document an install step.
- Do not build chains of plugin dependencies, or rely on parent skills invoking hidden child skills, until #86763/#88663 are resolved.

### Gaps
- Found no first-hand account of onboarding non-developers to plugins or marketplaces.

## 3. Separating engine code from business data and outputs; non-technical review and approval

### Takeaway
Little real practitioner discussion was found. What exists is vendor guidance: put outputs in a review queue where a human approves, edits or rejects before anything is sent, keep an audit log, and validate output before writing to Sheets.

### Cited Findings
- [VENDOR] Approval gates go before risky or customer-facing outputs, with audit trails. — [Databricks answers](https://answers.databricks.com/human-approval-tools-ai-outputs)
- [VENDOR] "Every draft lands in a review queue. You approve, edit, or reject." — [Arahi](https://arahi.ai/ai-agent/google_sheets/workflow-automation); manual checkpoints — [MindStudio](https://www.mindstudio.ai/blog/google-sheets-ai-smarter-automations-without-code)
- [ANECDOTE] An agent passed empty or malformed data into a Google Sheets node, so validate before writing. — [callin.io forum](https://community.callin.io/community/how-to/ai-agent-with-google-sheets-integration/)
- [OPINION] (HN Daily Driver thread) abirch prefers a dense spec as the source of truth, because undocumented requirements drift. — [HN 48289950](https://news.ycombinator.com/item?id=48289950)

### Inferences
- The consensus pattern, though thinly sourced: code and prompts in git; outputs in a human workspace (Drive or Sheets) with a status column (draft, approved, rejected) as the approval gate; and a validation script between the agent and the sheet.

### Gaps
- No Reddit or HN first-hand threads on a "git for engine, Drive for business data" split were found within the budget. Treat this as unverified practitioner consensus.

## 4. Workflow variants: config per variant vs copied folders

### Takeaway
No agent-specific practitioner discussion was found. Pipeline-tooling communities favour one pipeline plus a variant config or overrides, and report that copied folders make versioning hard.

### Cited Findings
- [VENDOR] Bruin: one pipeline file creates variants through variable overrides, "without copy-pasting." — [Bruin docs](https://getbruin.com/docs/bruin/pipelines/variants.html); Pimlico tags only the lines that differ — [Pimlico](https://pimlico.readthedocs.io/en/latest/core/variants.html); Microsoft declarative agents: one codebase plus an environment file per target, "without forking" — [MS Learn](https://learn.microsoft.com/ko-kr/microsoft-365/copilot/extensibility/declarative-agents-multi-environment)
- [ANECDOTE] A DVC user copied the pipeline into a folder per model with its own params. It worked, but "makes versioning difficult." — [DVC #7939](https://github.com/treeverse/dvc/issues/7939)

### Inferences
- One skill or script plus a per-variant config (lead source, campaign) when variants differ only in parameters. Fork only when the steps diverge structurally. This is my synthesis.

### Gaps
- No Claude Code-specific practitioner views were found.

## 5. Google Drive shared-drive structure for findability (sales teams)

### Takeaway
No r/sysadmin, r/gsuite or r/sales threads surfaced. Records-management guidance agrees on: broad-to-narrow hierarchy, folders by function or project rather than by person, one copy plus shortcuts, written naming conventions, and access through groups.

### Cited Findings
- [OPINION] "Start wide, go narrow" (department, then record series, then year); written naming conventions. — [Texas State Library](https://www.tsl.texas.gov/slrm/blog/2023/06/tips-for-folder-structure-design-and-cleanup/)
- [OPINION] Organise "by project, program or entity, not by staff name"; one central copy, with shortcuts instead of copies. — [ARC guidelines PDF, 2020](https://archatl.com/wp-content/uploads/2020/08/arc-guidelines-managing-shared-drives-20200616.pdf)
- [VENDOR] Department folders (for example a Sales folder with deals, onboarding and archive) suit work that stays within one team; project folders suit cross-team work. — [Dropbox blog](https://blog.dropbox.com/topics/work-culture/organize-shared-folders)
- [OPINION] Manage permissions through groups and use fewer shares (German sysadmin forum, not Reddit). — [administrator.de](https://administrator.de/forum/shared-folder-leitung-best-practice-bsp-1741112162.html)

### Gaps
- No Reddit sources were retrieved; the targeted searches returned none. Nothing was found on Google Shared Drive specifics, such as the per-shared-drive member limits or the absence of sub-folder permissions.

## Consensus vs disagreement (overall)
- Consensus:
  - Keep root instructions short.
  - Use skills with sharp descriptions.
  - Make important steps deterministic (scripts and hooks), because agents skip prose instructions.
  - Keep a human approval gate before anything external.
  - Use one source of truth and avoid copies.
- Disagreement:
  - How much configuration is worth it (HN: power-user practice vs over-engineering).
  - Vendor-specific CLAUDE.md vs neutral AGENTS.md.
  - Whether to tune prompts per model.
- Tooling reality (October 2026): plugin dependencies, pinning and auto-install are immature, with many open, silent-failure issues.
