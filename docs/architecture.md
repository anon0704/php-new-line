# Architecture

## Two kinds of building block

- **Skills** (`.claude/skills/<name>/SKILL.md`): written instructions Claude Code follows for work that needs judgment: research, choosing a pitch angle, writing, reviewing.
- **Scripts** (`scripts/`, one folder per lead source under `scripts/sources/<source>/`): code for mechanical work that must run the same way every time: collecting job ads, verifying an email address, rendering a PDF, sending a message. Skills call scripts; scripts never decide what to say.

## Runtime flow

```
job portals ──> [3] collect & rank prospects ──> prospect folder in the lane
                                                   │
                         ┌─────────────────────────┤
                         v                         v
              [2] contact discovery      [1] collateral preparation
                  (contacts.md)              (selling case, drafts, PDF, image)
                         └────────────┬────────────┘
                                      v
                         human approval of each send
                                      v
                         [4] send + record outcome
                                      v
                         human handles replies ([6] later)
```

Component 5 is one top-level skill that runs this chain for a prospect or a batch, stopping at the approval point.

## Handoffs

| From → to | What is handed over |
|---|---|
| 3 → 1, 2 | One prospect folder: exact company identity, domain/UEN where found, the job ad and source evidence |
| 2 → 4 | `contacts.md`: each route with provenance, role, verification status and channel readiness |
| 1 → 4 | Approved files plus intended recipient and channel |
| 4 → human | Send record: what went, to whom, when, result or error |

The full priorities, acceptance and limits are in [plans/engine-implementation-plan.md](plans/engine-implementation-plan.md).

## Where the rules come from

Skills read the business rules at run time from the workspace's `rules/` documents, found through `WORKSPACE_DIR` (see [data-boundary.md](data-boundary.md)). Changing what the engine says means editing those documents, not the skills.

## Workspace and lanes

Each business has one workspace, shared by its teams: `README.md`, `rules/`, `collateral/`, `lanes/`, `evidence/`, `working/`. A lane is one lead source and segment, in `lanes/<lane>/` (a lowercase hyphenated slug) holding `lane.md`, `prospects.csv`, `approvals.csv`, `reports/` and `prospects/<company>/`. Lanes share every workflow stage and differ only by `lane.md` (lead source, daily target, segment, and the `rules/messaging.md` sections the lane uses) and their source under `scripts/sources/<source>/`. A new lane is added by creating its folder and filling in `lane.md`. A business's `rules/` must hold approved business-model, sales-plan and messaging documents before the engine runs for it.

**One runner per lane.** Each lane is run by one user at a time. Only the agent writes the lane's CSVs, only for the lane it is running; people read them and ask the agent for changes.

**Status.** `prospects.csv` has one row per company with a `status` column, and workflow state is shown only there, never by moving files. Allowed values: `candidate`, `researching`, `pack-ready`, `approved`, `sent`, `replied`, `closed`.

**Approvals.** `approvals.csv` is add-only. Each row records approver (`APPROVER_NAME`), time, item, version, decision and an optional note; rows are never edited or deleted. An item's version is its file name plus a short hash of its contents. When a user approves, the agent first reads back the exact item and version, then adds one row. There is no bulk approval.

**Overlap.** When a lane run meets a company already in another lane (matched by UEN first, then by normalised company name: lowercase, without "Pte Ltd" and punctuation), the agent tells the user running the lane, notes it in that lane's `prospects.csv`, and takes no other action.
