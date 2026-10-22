---
title: Engine and workspace structure - Plan
type: refactor
date: 2026-10-21
topic: engine-structure-review
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Engine and workspace structure - Plan

## Goal Capsule

- **Objective:** a user can set up a working outreach engine for any business from the repo alone, and any user finds their lane's prospects, contacts, approvals and reports in one predictable place in that business's project folder, with every fact in exactly one home.
- **Means:** separate the engine (this repo) from one project folder per business, organise the workspace by lane, and make every skill the engine needs declared and installable (KTD1).
- **Product authority:** the operator (publisher). The Product Contract is approved. No repo or Drive change starts until they approve this change plan.
- **Execution profile:** file moves, renames and document rewrites in the repo and in PHP's project folder. No new code.
- **Stop conditions:** stop and ask the operator before deleting anything not listed in U5 or U6, before changing the substance of an operational business rule (R22), or when a file bound for the repo turns out to hold personal data (R1).
- **Who finishes:** an agent in this repo carries out U1 to U7 on branch `docs/system-shape-brainstorm`; the operator approves the pull request.
- **Open blockers:** none.

---

## Product Contract

### Summary

The repo becomes the engine: skills Claude Code can load directly, source scripts, and a setup guide. Each business gets its own project folder holding its rules, approved collateral and one folder per lane, linked to the engine by a single path setting. Lanes share every workflow stage and differ only by a short settings file and their lead source.

### Problem Frame

Files have scattered while the engine was being built and used for sales at the same time. Plans, research, prospect packs and drafts sit across `final/`, `working/`, `prospects/` and loose handoffs on the Drive, and the naming of `final/` versus `final/materials/` is unclear even to the operator. Agents and people both lose track of which file is current.

The engine's skills also depend on other skills that nothing declares or installs. On 21 Oct 2026 `skills/contact-discovery/SKILL.md` was changed to require `sales:account-research`, `prospecting` and `deep-research`. `prospecting` exists only in Codex's skill folder, `deep-research` names two different skills (Codex and Claude), and the repo's own skills are not in a folder Claude Code loads, so `/contact-discovery` cannot be invoked.

A second lane (BCA registered contractors) is about to start beside the first (job portals), and the engine is meant to be deployed for several businesses. Without a settled structure each new lane and business multiplies the scatter.

### Actors

- A1. The operator: builds and changes the engine and its rules; approves `rules/` changes, structural changes and collateral templates.
- A2. Engine runner (any user): sets up the machine and runs the engine from a Claude Code session opened in the repo, one runner per lane.
- A3. Workspace user (any user): opens a Claude Code session on the workspace to read prospect files and drafts, correct facts and record approvals.
- A4. Agent (Claude Code): runs the engine's skills against a workspace and records what users approve.

### Key Decisions

- **Engine in the repo, business data on the Drive, one path setting between them.** Code, skills and setup docs never hold business data; each business's workspace holds everything business-specific. (session-settled: user-approved — chosen over keeping the current mixed placement: the operator approved the two folder trees on 21 Oct 2026.) Governs R1, R2, R3, R4.
- **Lanes are settings plus a source, not copied folders of steps.** Copy-per-lane is how variants drift (Dubinsky et al. 2013; Krueger 2002). (session-settled: user-approved — chosen over per-lane copies of each stage: owner approved the simplified design.) Governs R3, R11, R12, R19.
- **Claude Code first.** (session-settled: user-directed — chosen over a tool-agnostic engine: Claude Code is a frontier coding agent and Codex support adds cost without a user asking for it.) Governs R5.
- **Simplest form that works.** No plugin or marketplace packaging, no lockfile or validation code, no status or batch folders, no decision-record files, no Drive Approvals feature. (session-settled: user-directed — chosen over the fuller research recommendations: the operator asked for one simplification pass because they tend to overbuild.) Governs R6, R13, R15.
- **Approvals are an add-only log per lane.** A mutable status field can let an approval silently carry over to an edited draft; an add-only row names who approved which version. (session-settled: user-approved — chosen over a status field alone and over Drive's built-in Approvals, which needs a paid Workspace plan PHP does not have.) Governs R15, R16.
- **External skills are installed where the user chooses, never copied into the repo.** Keeps one copy of each skill and honours "invoke skills, don't imitate them". (session-settled: user-directed — chosen over vendoring `prospecting` into the repo: the operator said install location is the user's choice as long as the project can invoke it.) Governs R6.
- **Replace, never stack.** Agents have followed old rules because they were still written in governance files, so the new structure replaces the old one outright. The operator gave free rein over structure and workflow wording, but not over operational business rules. (session-settled: user-directed — chosen over a narrow exception for `lane.md` and `approvals.csv` beside the existing "no new record files" rule: the operator wants one current rule set, not overrides.) Governs R11, R15, R21, R22, R23.
- **One workspace per business, shared by its teams.** (session-settled: user-directed — chosen over one workspace per team: one copy of the rules.) Governs R9.
- **Cross-lane overlaps go to the user running the lane.** (session-settled: user-directed — chosen over routing every overlap to the publisher, which bottlenecks other businesses.) Governs R20.
- **Lane rules live with the lane.** (session-settled: user-directed — chosen over lane sections inside each `rules/` document: everything about a lane sits in its folder, and `rules/` stays purely shared.) Governs R10, R12, R24, R25.
- **Named principles are the reference for structure questions.** (session-settled: user-directed — chosen over leaving the research in `docs/research/` only: sessions need one place that names the principles.) Governs R26.
- **GTM planning comes before the engine.** The engine runs for a business only once that business has approved rules. (session-settled: user-directed — chosen over leaving the order implicit.) Governs R18.

### Requirements

**Repo: the engine**

- R1. The repo holds no business data: no prospects, contacts, rules, approvals or reports, and no credentials. Data boundary per `docs/data-boundary.md`, updated to match this plan.
- R2. The repo's own skills live where Claude Code loads them when opened in the repo (`.claude/skills/`), so each can be invoked by name with no install step.
- R3. Source-specific collection code lives under one folder per lead source (`scripts/sources/<source>/`); `scripts/job-ads` becomes the job-portals source, and a BCA-directory source is added when that lane is built.
- R4. The engine finds the workspace through `WORKSPACE_DIR`, which is set once on each machine that runs the engine, in the repo's uncommitted `.claude/settings.local.json`; `additionalDirectories` in the same file grants Claude Code access to that folder. The repo's `CLAUDE.md` tells every skill to resolve workspace paths from `WORKSPACE_DIR`, and no skill or doc hard-codes a folder path. The business's brand guide is found the same way, through `BRAND_DIR`.
- R5. The README gives each reader a start point: setting up or running the engine goes to the setup guide; understanding or changing it goes to architecture and plans. Claude Code is stated as the supported agent.
- R6. The setup guide gives, in order: confirm the workspace's `rules/` meets R18, clone, set `WORKSPACE_DIR` (R4), install every external skill the engine invokes using one table that names each skill and where to find it, then a test run on one prospect that sends nothing.
- R7. Anyone may open Claude Code on the workspace folder. Its `CLAUDE.md` says how to record an approval (R15, R16), that `rules/` changes need the operator's approval, and that engine runs start in the repo.
- R8. Engine research that holds no personal or prospect data lives in the repo under `docs/research/`; research that names prospects or people stays in the workspace's `evidence/`.

**Project folder (workspace): one per business**

- R9. Each business has one workspace folder, shared by every team selling for it, with this top level: `README.md`, `rules/`, `collateral/`, `lanes/`, `evidence/` (sources that rules and prospects cite), `working/` (drafts awaiting approval). Besides the R7 `CLAUDE.md`, the workspace holds no agent-instruction files; engine instructions live only in the repo.
- R10. `rules/` holds only rules shared by every lane: business model, sales plan and messaging, including the one definition of each collateral item. `collateral/` holds reusable channel templates, and a template enters it only after the operator approves it. Prospect-specific packs stay in their prospect folders.
- R11. Each lane folder (`lanes/<lane>/`, named as a lowercase hyphenated slug) holds `lane.md`, `prospects.csv`, `approvals.csv`, `reports/` and `prospects/<company>/`. A new lane is added by creating its folder and filling in `lane.md`.
- R12. Each lane has its own `lane.md`, which a non-developer can edit. It holds the lane's settings (lead source, daily target, segment) and the rules that apply only to that lane: its need and angle, which collateral items its first-contact pack uses (picked from `rules/messaging.md`), its research signals, and its segment hypothesis. It cites shared rules and never copies them.
- R13. `prospects.csv` has one row per company with a status column whose allowed values are listed once in `docs/architecture.md`; workflow state is never shown by moving files between folders.
- R14. Each lane is run by one user at a time, and only the agent writes the lane CSVs, only for the lane it is running; people read them and ask the agent for changes, so synced copies never conflict.
- R15. `approvals.csv` is add-only: each row records time, item, version, decision and an optional note, and rows are never edited or deleted. An item's version is its file name plus a short hash of its contents, so an edit makes a new version and a sync alone does not.
- R16. When a user approves, the agent first reads back the exact item and version, then adds one row; there is no bulk approval.
- R17. The workspace `README.md` tells a user, in a few lines, to open their lane, check `prospects.csv`, and tell the agent what they approve.

**Order, lanes and overlap**

- R18. A business's `rules/` must hold approved business-model, sales-plan and messaging documents before the engine runs for it; the setup guide states this as its first step.
- R19. The existing prospect folders and `lead-tracker.csv` become the job-portals lane; `working/bca-companies-seed.csv` becomes the starting `prospects.csv` of the BCA-contractors lane.
- R20. When a lane run meets a company already in another lane, the agent tells the user running the lane and notes it in that lane's `prospects.csv`. Each lane that finds a company works it, so a company can be contacted by more than one lane.

**Lane rules and dependencies**

- R24. A rule that applies to one lane only lives in that lane's `lane.md`; a rule that applies to every lane lives in `rules/`. Lane-specific rules now in `rules/` (for the job-portals lane: the credibility comparison with a conventional hire, the PDF-in-place-of-a-CV route, the job-portal submission PDF in the pack, and the default job-portal emphasis) move to `lanes/job-portals/lane.md`.
- R25. Dependencies point one way: engine skills read `lane.md` and `rules/`; `lane.md` may cite `rules/` and `evidence/`; `rules/` never cites a lane. Evidence stays shared in `evidence/`, and any lane may cite it.
- R26. `docs/architecture.md` holds the named organising principles listed in KTD7, each with its name, a one-line meaning, how it applies here and its source; when a structure question is in doubt, these principles decide it. The repo `AGENTS.md` and the workspace `CLAUDE.md` point to that section.

**Replacing old structure**

- R21. Structural and workflow rules in the repo's agent files and the Drive's rule files are rewritten to describe only the new structure; superseded rules are removed, never kept beside the new ones or described as "instead of" or "no longer".
- R22. Operational business rules (for example what a lane targets, messaging, PDPA handling, approval before sending) keep their substance; only their location or wording changes.
- R23. The repo keeps no old material; git history is its archive. On the Drive, old material is kept only where an independent reviewer judges it necessary, and then in a folder beside the workspace, never inside it, so agents never meet it.

### Visualization

```mermaid
flowchart TB
  subgraph Repo["Repo: the engine"]
    S[".claude/skills/"]
    SC["scripts/sources/&lt;source&gt;/"]
    D["docs/: setup, architecture, data boundary, plans, research"]
    E["WORKSPACE_DIR setting"]
  end
  subgraph WS["Project folder: one per business"]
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

- AE1. **Covers R16, R15.** **Given** a user says "approve this prospect's email", **when** two versions of that email exist, **then** the agent names the current version and asks for confirmation before adding one row to `approvals.csv`.
- AE2. **Covers R20.** **Given** the job-portals lane finds a company already in the BCA-contractors lane, **then** the agent tells the user running the lane and notes it in the job-portals `prospects.csv`.
- AE3. **Covers R18.** **Given** a new business's workspace has an empty `rules/`, **when** a user follows the setup guide, **then** the guide stops them at step one until approved rules exist.

### Success Criteria

- A user, starting from a fresh clone and the setup guide alone, can install every required skill and complete a test run without asking the publisher.
- Any user can reach any prospect folder in their lane within four clicks of the workspace root (lanes, lane, prospects, company).
- No fact appears in both the repo and the workspace; each place holds only a pointer to the other.

### Scope Boundaries

**Deferred for later**
- Reviewing the ten channel drafts in the workspace's `working/collateral/` and approving the templates that enter `collateral/`. A business review session of its own.
- How a new business fills `rules/`: turning the nine-stage GTM review into a repeatable path. Needs its own session.
- The send-blocking check (no send without a matching approval row): built with the sending component.
- Reporting content and format.
- Whether `prospecting` and `sales:account-research` overlap enough to drop one: assessed in the contact-discovery work.
- A setup-check script: added only if a user asks for one.

**Outside this work**
- Changes beyond the Implementation Units below, which run once the operator approves this plan.
- Codex support, plugin packaging, version pinning, and Drive's paid Approvals feature.
- Building components 2 to 6 of the engine.
- Dependency matrices or tooling to track dependencies; deferred until a working system exists.

### Dependencies / Assumptions

- Users approve in a Claude Code session opened on the workspace (R7).
- Each workspace is any folder the user chooses (local, Google Drive or OneDrive) reachable as a local path; no Google Workspace-only features are used.
- Anthropic's `knowledge-work-plugins` publishes no version tags (checked with `gh` on 21 Oct 2026), so setup records exact install commands rather than pinned versions.

### Outstanding Questions

**Deferred to Implementation**
- The original published source of the `prospecting` skill pack, so the setup table can name where to find it (U4).

### Sources / Research

- `docs/research/engine-structure/`: the cited evidence behind these decisions. Key anchors: Parnas 1972 and Dubinsky et al. 2013 on decomposition and variants; Bergman et al. 2008 and 2010 on navigation over search and shallow folders; Yin et al. 2011 on configuration errors; Parasuraman and Manzey 2010 on automation bias in approvals.
- `docs/plans/engine-implementation-plan.md`: component build order, unchanged by this plan.

Product Contract preservation: changed R8 (engine research with prospect data stays in `evidence/`, so nothing needs redacting) and R10 (collateral templates enter only after publisher approval), both approved by the operator on 21 Oct 2026. All other R-IDs unchanged.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **One branch, one pull request, Drive changed only after the repo change is ready.** The skills and the Drive must switch to the new paths together, so the Drive moves (U5, U6) run only after U2 to U4 are reviewed, and the pull request merges straight after. Governs R1 to R8.
- KTD2. **Workspace moves keep each file whole.** Company folders, rules documents and evidence move unchanged apart from path references; Drive version history is the safety net, so no backup copy is made.
- KTD3. **Operational rules from the Drive `AGENTS.md` go to their one owner before that file is deleted.** Business rules go to `rules/` documents; engine method (the six-step collateral method, the pack-complete check, reading messaging first) goes to the repo skills and `AGENTS.md`. Governs R9, R21, R22.
- KTD4. **Overlap detection matches UEN first, then normalised company name** (lowercase, without "Pte Ltd" and punctuation). Governs R20.
- KTD5. **`prospects.csv` keeps today's tracker columns and adds `status`.** Status values, listed once in `docs/architecture.md`: `candidate`, `researching`, `pack-ready`, `approved`, `sent`, `replied`, `closed`. Governs R13.
- KTD6. **Old Drive material moves to one sibling folder**, `accounting-workflow-consulting-local-smes-archive/`, beside the workspace; links into it from `rules/` documents are removed, not repointed. Governs R23.

- KTD7. **The organising principles, in `docs/architecture.md`:** Single Source of Truth; Information Hiding (Parnas 1972); Near-Decomposability (Simon 1962), the engine and workspaces meeting only at `WORKSPACE_DIR`; Variability as Configuration, not Clone-and-Own (product-line engineering; Dubinsky et al. 2013); Uses Hierarchy, one-way dependencies (Parnas 1979; named Acyclic Dependencies Principle by R. C. Martin); Navigation over Search, shallow predictable folders (Bergman et al. 2008, 2010); Add-only Audit Log (event sourcing); Configuration Checked at Setup (Yin et al. 2011); Replace, Don't Stack (house rule, the operator). Sources are in `docs/research/engine-structure/`. Governs R26.

### Assumptions

- The 21 Oct contact-discovery edits reflect the operator's decisions and are committed as they stand (U1), then path-updated with everything else.
- PHP's brand guide stays in its own folder, found at `BRAND_DIR`; the workspace holds no copy of it.

### Sequencing

U1, U2, U3, U4 on the branch in the repo; the operator reviews; then U5 and U6 on the Drive; then U7; then merge.

---

## Implementation Units

### U1. Baseline commit

- **Goal:** start from a clean tree.
- **Requirements:** none directly; keeps the 21 Oct decisions.
- **Files:** `skills/contact-discovery/SKILL.md`, `docs/plans/contact-discovery-plan.md`, `docs/plans/engine-implementation-plan.md`, this plan.
- **Approach:** commit the pending edits as they stand.
- **Test expectation:** none -- no behaviour change.
- **Verification:** `git status` is clean.

### U2. Repo moves

- **Goal:** put repo files where R2, R3 and R8 say.
- **Requirements:** R2, R3, R8.
- **Files:** `skills/*` to `.claude/skills/*`; `scripts/job-ads/*` to `scripts/sources/job-portals/*`; `reports/Engine structure research.md` and `research_notes/Engine structure research/*` to `docs/research/engine-structure/`; `.gitignore` gains `.claude/settings.local.json`.
- **Approach:** `git mv` only, so history follows each file.
- **Test expectation:** none -- moves only.
- **Verification:** Claude Code opened in the repo lists `collateral-prep` and `contact-discovery` as invocable skills.

### U3. Repo rule and doc rewrites

- **Goal:** every repo file describes only the new structure.
- **Requirements:** R1, R4, R5, R13, R20, R21, R22; KTD3, KTD4, KTD5.
- **Files:** `AGENTS.md`, `CLAUDE.md`, `README.md`, `STRATEGY.md`, `docs/architecture.md`, `docs/data-boundary.md`, `docs/plans/engine-implementation-plan.md`, `docs/plans/contact-discovery-plan.md`, `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/contact-discovery/SKILL.md`.
- **Approach:**
  - `CLAUDE.md` and `AGENTS.md` say every workspace path resolves from `WORKSPACE_DIR`; `AGENTS.md` takes the engine-method rules named in KTD3.
  - `docs/architecture.md` adds lanes, the status values (KTD5), one runner per lane (R14), the approval version (R15) and overlap handling (R20, KTD4).
  - `docs/data-boundary.md` becomes one table of repo versus workspace, using the new folder names.
  - Skills and plans swap the hard-coded Drive path and the `final/`, `prospects/` and `working/` references for `WORKSPACE_DIR`-relative `rules/`, `lanes/<lane>/` and `evidence/` paths, and drop links into the Drive archive.
  - README sends setup and running to the setup guide and understanding or changing the engine to architecture and plans, and names Claude Code as the supported agent.
- **Test expectation:** none -- documents.
- **Verification:** the U7 search finds no old path or folder name in the repo outside this plan and `docs/research/`.

### U4. Setup guide

- **Goal:** a user can set up a machine from `docs/setup.md` alone.
- **Requirements:** R4, R6, R7, R18.
- **Files:** `docs/setup.md`.
- **Approach:** the R6 steps in order:
  - check the workspace's `rules/`;
  - clone;
  - set `WORKSPACE_DIR` in `.claude/settings.local.json`;
  - list the external skills in one table naming each skill and where to find it;
  - for a reviewing user: install Claude Code and open it on the workspace folder, nothing else;
  - run a no-send test on an existing pack in `lanes/job-portals/prospects/`.
- **Test expectation:** none -- document.
- **Verification:** the U7 setup walk-through.

### U5. Drive restructure

- **Goal:** the workspace matches R9 to R19 and R23.
- **Requirements:** R9 to R19, R23; KTD2, KTD5, KTD6.
- **Files (workspace-relative):**
  - `final/` becomes `rules/`. `final/materials/README.md` becomes `collateral/README.md` and gains the line that a template enters only after the operator approves it.
  - `prospects/<company>/` moves to `lanes/job-portals/prospects/<company>/`. `prospects/lead-tracker.csv` becomes `lanes/job-portals/prospects.csv` with a `status` column: `pack-ready` where the company folder holds a complete pack, otherwise `candidate`. `top25-profiles.md` and the `dnc-check*` files move to `lanes/job-portals/reports/`.
  - `working/bca-companies-seed.csv` becomes `lanes/bca-contractors/prospects.csv`, every row with `status` set to `candidate`.
  - Each lane gets `lane.md` (four settings), `approvals.csv` (header row only) and `reports/`.
  - Into `evidence/`: `prospects/portal-access.md`, `prospects/construction-hiring-employers.csv`, `working/collateral/research/*`, `working/contact-discovery-research.md`, `working/linkedin-automation-*.md`, `working/mobile-source-research.md`, the two Cursor PDFs, and the contents of `reports/` and `research_notes/`.
  - `archive/` moves out to the sibling `accounting-workflow-consulting-local-smes-archive/`.
  - A new `README.md` for users (R17) and a new `CLAUDE.md` for their sessions (R7), written after U6 deletes the old one.
  - Deleted: `prospect-collateral-brief.md`, `prospect-contact-brief.md`, `structure-review-handoff.md`, `handoff-business-review-closeout.md`, `working/contact-discovery-plan.md`, `working/engine-implementation-plan.md`, `working/collateral-brief-claude.md`, `working/2026-10-15-ai-sales-system-ideation.html`, `evidence/job-ad-data/SCRIPTS-MOVED.md`, and the emptied `reports/` and `research_notes/`.
  - `working/collateral/01-email` to `10-meeting-deck` stay as drafts.
- **Approach:** move on the synced path, one lane at a time; no content edits except the CSV columns.
- **Test expectation:** none -- file moves.
- **Verification:** after U6, the workspace top level holds exactly `README.md`, `CLAUDE.md`, `rules/`, `collateral/`, `lanes/`, `evidence/` and `working/`, plus the two live handoffs until their sessions run.

### U6. Drive rule rewrites and live handoffs

- **Goal:** the `rules/` documents and the two live handoffs describe only the new structure.
- **Requirements:** R21, R22; KTD3, KTD6.
- **Files:** `rules/business-model.md`, `rules/sales-plan.md`, `rules/messaging.md`, `contact-round-handoff.md`, `lane-b-bca-strategy-handoff.md`, and line 23 of `05_MARKETING/AGENTS.md` (its messaging link and its pointer to the project `AGENTS.md`, both to `rules/`).
- **Approach:**
  - Swap old folder paths for new ones and remove archive links (KTD6).
  - Remove the stage-paper archiving workflow from `business-model.md` and the full Drive path from `sales-plan.md`.
  - Move these business rules from the Drive `AGENTS.md` into `rules/`: research independent of Eric's output, hypothesis mode, sender details (into `messaging.md`), and recommendations becoming decisions only on the operator's approval.
  - Each live handoff keeps its task with new paths and is deleted once its session has run.
  - Once the business rules above are in `rules/`, delete the workspace `AGENTS.md` and replace the workspace `CLAUDE.md` with the R7 version.
- **Test expectation:** none -- documents.
- **Verification:** an independent reviewer compares each rewritten rule with its original and confirms the substance is unchanged (R22).

### U7. Verify

- **Goal:** prove the new structure works end to end.
- **Requirements:** Success Criteria; AE1 to AE3.
- **Files:** none changed.
- **Approach:**
  - Search the repo (outside the files U3 excludes) and the workspace for the old Drive path, `final/` other than `05_MARKETING/final/brand/`, `prospects/lead-tracker`, `archive/`, "instead of" and "no longer".
  - Walk through `docs/setup.md` on this PC as a new user would.
  - Run one no-send test on an existing prospect.
  - Approve one draft item to check AE1.
- **Test expectation:** none -- verification only.
- **Verification:** every check passes, and `Invoke-LocalCI.ps1` passes before push.

---

### U8. Lane rules move into `lane.md`

- **Goal:** `rules/` holds only shared rules; each lane's own rules sit in its `lane.md`.
- **Requirements:** R10, R12, R24, R25.
- **Files (workspace):** `rules/messaging.md`, `rules/sales-plan.md`, `rules/business-model.md`, `lanes/job-portals/lane.md`, `lanes/bca-contractors/lane.md`.
- **Approach:** move the job-portal-specific rules listed in R24, and any other rule that names only one lane, into `lanes/job-portals/lane.md`; keep each collateral item's definition in `rules/messaging.md`; replace the "messaging sections" setting in both `lane.md` files with the lane-rules part; leave `lanes/bca-contractors/lane.md` rules empty for the lane B session to fill.
- **Test expectation:** none -- documents.
- **Verification:** an independent reviewer confirms every moved rule kept its substance, no rule appears in two places, and nothing in `rules/` cites a lane.

### U9. Named principles

- **Goal:** one reference section for structure questions.
- **Requirements:** R26; KTD7.
- **Files:** `docs/architecture.md`, `AGENTS.md`, workspace `CLAUDE.md`.
- **Approach:** add "Organising principles" to `docs/architecture.md` with the KTD7 principles; add a one-line pointer in `AGENTS.md` and the workspace `CLAUDE.md`.
- **Test expectation:** none -- documents.
- **Verification:** each principle has name, meaning, application and source; both pointers resolve.

---

## Verification Contract

| Check | How | When |
|---|---|---|
| No old paths or superseded wording | search per U7 | after U3 and after U6 |
| Skills invocable | open Claude Code in the repo and list skills | after U2 |
| Setup works from the guide alone | follow `docs/setup.md` | U7 |
| Approval read-back and log row | AE1 on a draft item | U7 |
| Local gate | `Invoke-LocalCI.ps1` | before push |

## Definition of Done

- U1 to U7 verified, and no file outside the U5 and U6 lists was deleted.
- Repo and workspace match the Visualization above; the Drive `AGENTS.md` is gone, its business rules live in `rules/`, and the workspace `CLAUDE.md` holds only the R7 workspace-session instructions.
- No superseded rule or "instead of" wording remains in any agent or rule file.
- The operator has approved and merged the pull request.

### Deferred to Follow-Up Work

- Approving channel templates into `collateral/` (see Scope Boundaries).
- The GTM-planning path for a new business, and the `prospecting` and `account-research` overlap check.
- The cross-model review, skipped by the operator on 21 Oct 2026.
