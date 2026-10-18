# Architecture

## Two kinds of building block

- **Skills** (`skills/<name>/SKILL.md`): written instructions an AI agent (Claude Code or Codex) follows for work that needs judgment: research, choosing a pitch angle, writing, reviewing.
- **Scripts** (`scripts/`): code for mechanical work that must run the same way every time: collecting job ads, verifying an email address, rendering a PDF, sending a message. Skills call scripts; scripts never decide what to say.

## Runtime flow

```
job portals ──> [3] collect & rank prospects ──> prospect folder on Drive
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

Skills read the business rules at run time from the Drive `final/` documents (see [data-boundary.md](data-boundary.md)). Changing what the engine says means editing those documents, not the skills.
