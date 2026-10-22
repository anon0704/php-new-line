# Architecture

## Two kinds of building block

- **Skills** (`.claude/skills/<name>/SKILL.md`): written instructions Claude Code follows for work that needs judgment: research, choosing a pitch angle, writing, reviewing.
- **Scripts** (`scripts/`): code for mechanical work that must run the same way every time: collecting job ads, rendering a PDF, sending a message. Skills call scripts; scripts never decide what to say.

## Runtime flow

```
lane's lead source ──> [3] collect & rank prospects ──> prospect folder in the lane
                                      v
                         [2] contact discovery and [1] collateral preparation
                                work from that folder
                                      v
                         human approval of each send
                                      v
                         [4] send + record outcome
                                      v
                         human handles replies ([6] later)
```

[5] runs this chain for a prospect or a batch, stopping at the approval point. The order of [2] and [1], whether [1] keeps its own prospect identification, and the form of [5] are delivery decisions in [plans/engine-implementation-plan.md](plans/engine-implementation-plan.md).

## Handoffs

| From → to | What is handed over |
|---|---|
| 3 → 1, 2 | One prospect folder: exact company identity, domain/UEN where found, the lead-source evidence (for example the job ad) |
| 2 → 4 | `contacts.md`: each route with provenance, published/inferred label, role, coverage and uncertainty, and channel readiness |
| 1 → 4 | Approved files in final sendable form, with no bracket placeholders such as `[Name]`, plus intended recipient and channel |
| 4 → human | Send record: what went, to whom, when, result or error |

Build state, order and acceptance are in [plans/engine-implementation-plan.md](plans/engine-implementation-plan.md), not here.

## Where the rules come from

Skills read the business rules at run time from the workspace's `rules/` documents, found through `WORKSPACE_DIR` (see [data-boundary.md](data-boundary.md)). Changing what the engine says means editing those documents, not the skills.

Engine skills run only in a Claude Code session opened in this repository, which is where `.claude/skills/` and `WORKSPACE_DIR` load. A session opened on the workspace reads it, corrects facts and records approvals.

## Workspace and lanes

Each business has one workspace, shared by its teams: `README.md`, `rules/`, `collateral/`, `lanes/`, `evidence/`, `working/`. A lane is one lead source and segment, in `lanes/<lane>/` (a lowercase hyphenated slug) holding `lane.md`, `prospects.csv`, `approvals.csv`, `reports/` and `prospects/<company>/`. Lanes share every workflow stage and differ only by `lane.md` and their lead source. `lane.md` holds the lane's settings (lead source, daily target, segment) and the rules that apply only to that lane: need and angle, the collateral items its first-contact pack uses, research signals, segment hypothesis and any open datasets for contact research. Rules shared by every lane, including each collateral item's definition, live in `rules/`. A business's `rules/` must hold approved business-model, sales-plan and messaging documents before the engine runs for it.

**One runner per lane.** Each lane is run by one user at a time. Only the agent writes the lane's CSVs, only for the lane it is running; people read them and ask the agent for changes.

**Status.** `prospects.csv` has one row per company with a `status` column, and workflow state is shown only there, never by moving files. Allowed values: `candidate`, `researching`, `pack-ready`, `approved`, `sent`, `replied`, `closed`.

**Approvals.** `approvals.csv` is add-only. Each row records time, item, version, decision and an optional note; rows are never edited or deleted. An item's version is its file name plus a short hash of its contents. When a user approves, the agent first reads back the exact item and version, then adds one row. There is no bulk approval.

**Adding a lane.** A lane is a lead source, a segment and a new `lane.md`, never a new engine.

1. Check demand: search the job portals for that segment's accounting or admin ads and save what you find in `evidence/`.
2. Don't open the lane if demand is weak, most companies are already in another lane, the source lists named individuals, or few entries have a phone or email.
3. Write the segment's selling case: its need, angles and evidence.
4. Create `lanes/<lane>/` and fill in `lane.md`, using an existing lane's `lane.md` as the pattern.
5. Run one prospect through the engine and check its pack (collateral-prep's pack check) before setting a daily target.

**Overlap.** When a lane run meets a company already in another lane (matched by UEN first, then by normalised company name: lowercase, without "Pte Ltd" and punctuation), the agent tells the user running the lane and notes it in that lane's `prospects.csv`. Each lane that finds a company works it, so a company can be contacted by more than one lane.

## Organising principles

These decide any structure question. Sources and evidence: [research/engine-structure/](research/engine-structure/).

| Principle | Meaning | How it applies here | Source |
|---|---|---|---|
| Single Source of Truth | Each fact lives in one place; everywhere else cites it. | Shared rules in `rules/`, lane rules in `lane.md`, engine method in the skills; never copied. | Data-management practice |
| Information Hiding | Put each decision likely to change behind one boundary. | A lane's source, target and angle live in its `lane.md`; changing one touches nothing else. | Parnas 1972 |
| Near-Decomposability | Parts interact strongly inside, weakly across. | The engine meets a business only at its per-machine settings `WORKSPACE_DIR` and `BRAND_DIR`. | Simon 1962 |
| Variability as Configuration, not Clone-and-Own | Variants are settings of one shared system, never copies of it. | A lane is settings plus a source; the engine stages are never copied per lane. | Product-line engineering; Dubinsky et al. 2013 |
| Uses Hierarchy (Acyclic Dependencies) | Dependencies point one way, with no cycles. | Engine skills read `lane.md` and `rules/`; `lane.md` may cite `rules/` and `evidence/`; `rules/` never cites a lane. | Parnas 1979; Acyclic Dependencies Principle: R. C. Martin |
| Navigation over Search | People find files by browsing, so keep folders shallow and predictable. | Lane folders sit at a fixed shallow path, `lanes/<lane>/`; state is a column, not a folder move. | Bergman et al. 2008, 2010 |
| Add-only Audit Log | Record decisions as appended events, never edits. | `approvals.csv` rows are never edited or deleted. | Event sourcing practice |
| Configuration Checked at Setup | Most deployment failures are wrong settings; check them before running. | Setup confirms `rules/`, `WORKSPACE_DIR` and `BRAND_DIR` before any run. | Yin et al. 2011 |
| Replace, Don't Stack | A changed rule replaces the old text; no overrides or history in rules. | A changed rule replaces the old text, with no override layers. The dated decision log (`evidence/decision-log.md` in the workspace) records past decisions and is not rules. | House rule (the operator) |
