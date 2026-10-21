---
title: Engine and workspace structure - Plan
type: refactor
date: 2026-10-21
topic: engine-structure-review
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
---

# Engine and workspace structure - Plan

## Goal Capsule

- **Objective:** PHP's IT team can set up a working outreach engine for any business from the repo alone, and each sales or BD user finds their lane's prospects, contacts, approvals and reports in one predictable place in that business's Drive workspace, with every fact in exactly one home.
- **Means:** separate the engine (this repo) from one Drive workspace per business, organise the workspace by lane, and make every skill the engine needs declared and installable.
- **Product authority:** Letitia (publisher). This plan sets the end state only. The agreed sequence is: end state (this plan), then an audit of current state, then a change plan, then the change. Nothing moves until she approves each step.
- **Open blockers:** none.

---

## Product Contract

### Summary

The repo becomes the engine: skills Claude Code can load directly, source scripts, and a setup guide for IT. Each business gets its own Drive workspace holding its rules, approved collateral and one folder per lane, linked to the engine by a single path setting. Lanes share every workflow stage and differ only by a short settings file and their lead source.

### Problem Frame

Files have scattered while the engine was being built and used for sales at the same time. Plans, research, prospect packs and drafts sit across `final/`, `working/`, `prospects/` and loose handoffs on the Drive, and the naming of `final/` versus `final/materials/` is unclear even to the owner. Agents and people both lose track of which file is current.

The engine's skills also depend on other skills that nothing declares or installs. On 21 Oct 2026 `skills/contact-discovery/SKILL.md` was changed to require `sales:account-research`, `prospecting` and `deep-research`. `prospecting` exists only in Codex's skill folder, `deep-research` names two different skills (Codex and Claude), and the repo's own skills are not in a folder Claude Code loads, so `/contact-discovery` cannot be invoked.

A second lane (BCA registered contractors) is about to start beside the first (job portals), and the engine is meant to be deployed by PHP's IT team for several businesses. Without a settled structure each new lane and business multiplies the scatter.

### Actors

- A1. Publisher (Letitia): builds and changes the engine and its rules; approves structural changes.
- A2. IT team: installs, configures and maintains the engine for each business and its users; troubleshoots ("why only 2 prospects today?"). Works from the repo.
- A3. Sales/BD user: works one lane at a time in the business's Drive workspace; reviews prospects, briefs and contacts; approves by telling the agent. Never needs to know how the engine works.
- A4. Agent (Claude Code): runs the engine's skills against a workspace and records what users approve.

### Key Decisions

- **Engine in the repo, business data on the Drive, one path setting between them.** Code, skills and IT docs never hold business data; each business's workspace holds everything business-specific. (session-settled: user-approved — chosen over keeping the current mixed placement: the owner approved the two folder trees on 21 Oct 2026.) Governs R1, R2, R3, R4.
- **Lanes are settings plus a source, not copied folders of steps.** Copy-per-lane is how variants drift (Dubinsky et al. 2013; Krueger 2002). (session-settled: user-approved — chosen over per-lane copies of each stage: owner approved the simplified design.) Governs R3, R11, R12, R19.
- **Claude Code first.** (session-settled: user-directed — chosen over a tool-agnostic engine: Claude Code is a frontier coding agent and Codex support adds cost without a user asking for it.) Governs R5.
- **Simplest form that works.** No plugin or marketplace packaging, no lockfile or validation code, no status or batch folders, no decision-record files, no Drive Approvals feature. (session-settled: user-directed — chosen over the fuller research recommendations: the owner asked for one simplification pass because she tends to overbuild.) Governs R6, R13, R15.
- **Approvals are an add-only log per lane.** A mutable status field can let an approval silently carry over to an edited draft; an add-only row names who approved which version. (session-settled: user-approved — chosen over a status field alone and over Drive's built-in Approvals, which needs a paid Workspace plan PHP does not have.) Governs R15, R16.
- **External skills are installed where the user chooses, never copied into the repo.** Keeps one copy of each skill and honours "invoke skills, don't imitate them". (session-settled: user-directed — chosen over vendoring `prospecting` into the repo: the owner said install location is the user's choice as long as the project can invoke it.) Governs R6.
- **Replace, never stack.** Agents have followed old rules because they were still written in governance files, so the new structure replaces the old one outright. The owner gave free rein over structure and workflow wording, but not over operational business rules. (session-settled: user-directed — chosen over a narrow exception for `lane.md` and `approvals.csv` beside the existing "no new record files" rule: the owner wants one current rule set, not overrides.) Governs R11, R15, R21, R22, R23.
- **One workspace per business, shared by its teams.** (session-settled: user-directed — chosen over one workspace per team: one copy of the rules.) Governs R9.
- **Cross-lane overlaps go to the user running the lane.** (session-settled: user-directed — chosen over routing every overlap to the publisher, which bottlenecks other businesses.) Governs R20.
- **GTM planning comes before the engine.** The engine runs for a business only once that business has approved rules. (session-settled: user-directed — chosen over leaving the order implicit.) Governs R18.

### Requirements

**Repo: the engine**

- R1. The repo holds no business data: no prospects, contacts, rules, approvals or reports, and no credentials. Data boundary per `docs/data-boundary.md`, updated to match this plan.
- R2. The repo's own skills live where Claude Code loads them when opened in the repo (`.claude/skills/`), so each can be invoked by name with no install step.
- R3. Source-specific collection code lives under one folder per lead source (`scripts/sources/<source>/`); `scripts/job-ads` becomes the job-portals source, and a BCA-directory source is added when that lane is built.
- R4. The engine finds the workspace through `WORKSPACE_DIR`, which IT sets once per user machine in the repo's uncommitted `.claude/settings.local.json`. The same file holds `APPROVER_NAME` (the user's name), lists `WORKSPACE_DIR` as an additional directory Claude Code may use, and denies agents any read of the workspace's `archive/` (file reads and shell). The repo's `CLAUDE.md` tells every skill to resolve workspace paths from `WORKSPACE_DIR`, and no skill or doc hard-codes a Drive path.
- R5. The README gives each reader a start point: IT goes to the setup guide, the publisher to architecture and plans. Claude Code is stated as the supported agent.
- R6. The setup guide gives IT, in order: confirm the workspace's `rules/` meets R18, clone, set the R4 settings, install every external skill the engine invokes from one table (full skill name, source, exact install command), then a test run on one prospect that sends nothing. Today the table holds `sales:account-research`, `prospecting`, `anthropic-skills:deep-research` and the compound-engineering plugin.
- R7. IT gives each sales user Claude Code with a shortcut that opens it in the repo, already configured per R4, so the user never touches a terminal or a setting.
- R8. Engineering research about the engine lives in the repo under `docs/research/`; the current `research_notes/` and `reports/` folders move there.

**Drive workspace: one per business**

- R9. Each business has one workspace folder, shared by every team selling for it, with this top level: `README.md`, `rules/`, `collateral/`, `lanes/`, `evidence/` (sources that rules and prospects cite), `working/` (drafts awaiting approval), `archive/`. The workspace holds no agent-instruction files; agents take instructions only from the repo.
- R10. `rules/` holds the approved business model, sales plan and messaging (today's `final/` documents); `collateral/` holds approved reusable collateral (today's `final/materials/`). Prospect-specific packs stay in their prospect folders.
- R11. Each lane folder (`lanes/<lane>/`, named as a lowercase hyphenated slug) holds `lane.md`, `prospects.csv`, `approvals.csv`, `reports/` and `prospects/<company>/`. A new lane is added by creating its folder and filling in `lane.md`.
- R12. `lane.md` holds four plain settings a non-developer can edit: lead source, daily target, segment, and which `rules/messaging.md` sections the lane uses. It references rules; it never copies them.
- R13. `prospects.csv` has one row per company with a status column whose allowed values are listed once in `docs/architecture.md`; workflow state is never shown by moving files between folders.
- R14. Each lane is run by one user at a time, and only the agent writes the lane CSVs, only for the lane it is running; people read them and ask the agent for changes, so synced copies never conflict.
- R15. `approvals.csv` is add-only: each row records approver (`APPROVER_NAME`), time, item, version, decision and an optional note, and rows are never edited or deleted. An item's version is its file name plus a short hash of its contents, so an edit makes a new version and a sync alone does not.
- R16. When a user approves, the agent first reads back the exact item and version, then adds one row; there is no bulk approval.
- R17. The workspace `README.md` tells a sales user, in a few lines, to open their lane, check `prospects.csv`, and tell the agent what they approve.

**Order, lanes and overlap**

- R18. A business's `rules/` must hold approved business-model, sales-plan and messaging documents before the engine runs for it; the setup guide states this as its first step.
- R19. The existing prospect folders and `lead-tracker.csv` become the job-portals lane; `working/bca-companies-seed.csv` becomes the starting `prospects.csv` of the BCA-contractors lane.
- R20. When a lane run meets a company already in another lane, the agent tells the user running the lane, notes it in that lane's `prospects.csv`, and takes no other action.

**Replacing old structure**

- R21. Structural and workflow rules in the repo's agent files and the Drive's rule files are rewritten to describe only the new structure; superseded rules are removed, never kept beside the new ones or described as "instead of" or "no longer".
- R22. Operational business rules (for example what a lane targets, messaging, PDPA handling, approval before sending) keep their substance; only their location or wording changes.
- R23. The repo keeps no old material; git history is its archive. On the Drive, old material goes to `archive/` only where an independent reviewer judges it necessary, and agents cannot read it (R4).

### Visualization

```mermaid
flowchart TB
  subgraph Repo["Repo: the engine (IT)"]
    S[".claude/skills/"]
    SC["scripts/sources/&lt;source&gt;/"]
    D["docs/: setup, architecture, data boundary, plans, research"]
    E["WORKSPACE_DIR setting"]
  end
  subgraph WS["Drive workspace: one per business (sales/BD)"]
    R["rules/"]
    C["collateral/"]
    L1["lanes/job-portals/"]
    L2["lanes/bca-contractors/"]
  end
  E -->|points to| WS
  S -->|reads| R
  S -->|writes prospects, approvals| L1
  S -->|writes prospects, approvals| L2
```

### Acceptance Examples

- AE1. **Covers R16, R15.** **Given** a sales user says "approve the Greenbay email", **when** two versions of that email exist, **then** the agent names the current version and asks for confirmation before adding one row to `approvals.csv`.
- AE2. **Covers R20.** **Given** the job-portals lane finds a company already in the BCA-contractors lane, **then** the agent tells the user running the lane and notes it in the job-portals `prospects.csv`.
- AE3. **Covers R18.** **Given** a new business's workspace has an empty `rules/`, **when** IT follows the setup guide, **then** the guide stops them at step one until approved rules exist.

### Success Criteria

- IT, starting from a fresh clone and the setup guide alone, can install every required skill and complete a test run without asking the publisher.
- A sales user can reach any prospect folder in their lane within four clicks of the workspace root (lanes, lane, prospects, company).
- No fact appears in both the repo and the Drive; each place holds only a pointer to the other.

### Scope Boundaries

**Deferred for later**
- How a new business fills `rules/`: turning the nine-stage GTM review into a repeatable path. Needs its own session.
- The send-blocking check (no send without a matching approval row): built with the sending component.
- Reporting content and format.
- Whether `prospecting` and `sales:account-research` overlap enough to drop one: assessed in the contact-discovery work.
- A setup-check script: added only if IT asks for one.

**Outside this work**
- Moving, renaming or editing any file. This plan sets the end state; the audit and change plan follow.
- Codex support, plugin packaging, version pinning, and Drive's paid Approvals feature.
- Building components 2 to 6 of the engine.

### Dependencies / Assumptions

- Sales users approve through Claude Code opened from the R7 shortcut; the owner described this workflow (open the lane, tell the agent what is approved).
- Each workspace is an ordinary Google Drive synced to a local path; no Workspace-only features are used.
- Anthropic's `knowledge-work-plugins` publishes no version tags (checked with `gh` on 21 Oct 2026), so setup records exact install commands rather than pinned versions.

### Outstanding Questions

**Deferred to Planning**
- How the agent detects that a company is already in another lane (for example UEN first, then normalised company name).
- Which statements in each agent and rule file are structural or workflow rules (replaced under R21) and which are operational business rules (kept under R22); the independent reviewer checks this classification.
- Where `prospecting` is installed for Claude Code (user-level or project-level) and from what source, given it currently exists only under the Codex skills folder.
- The full move list from the current Drive and repo layout, including loose handoffs, `prospects/` side files (DNC lists, portal access, top-25 profiles) and Drive signboards. This is the audit step.
- Which existing docs and Drive rules need rewording after the move, including Drive-era links in `docs/plans/engine-implementation-plan.md` and hard-coded Drive paths in `AGENTS.md`, `docs/data-boundary.md` and `skills/collateral-prep/SKILL.md`.

### Sources / Research

- `docs/research/` (currently `reports/Engine structure research.md` and `research_notes/Engine structure research/`): the cited evidence behind these decisions. Key anchors: Parnas 1972 and Dubinsky et al. 2013 on decomposition and variants; Bergman et al. 2008 and 2010 on navigation over search and shallow folders; Yin et al. 2011 on configuration errors; Parasuraman and Manzey 2010 on automation bias in approvals.
- `docs/plans/2026-10-18-1700-feat-system-shape-and-it-handover-plan.md`: the earlier placement decisions this plan refines.
- `docs/plans/engine-implementation-plan.md`: component build order, unchanged by this plan.
