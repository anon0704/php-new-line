# Architecture

## Two kinds of building block

- **Skills** (`.claude/skills/<name>/SKILL.md`): written instructions Claude Code follows for work that needs judgment: research, choosing a pitch angle, writing, reviewing.
- **Scripts** (`scripts/`): code for mechanical work that must run the same way every time: collecting job ads, rendering a PDF, sending a message. Skills call scripts; scripts never decide what to say.

## Runtime flow

```
lane's lead source ──> [3] collect & rank prospects ──> prospect folder in the lane
                                      v
                         [2] contact discovery, then [1] collateral preparation,
                                work from that folder
                                      v
                         [4] send within the daily cap + log each send
                                      v
                         owner audits the send logs
                                      v
                         [6] reply desk: record + classify WhatsApp replies,
                             ping the Robins group with a chase draft
                                      v
                         human sends the chase
```

[5] runs this chain for a prospect or a batch, up to the send queue. [2] and then [1] work from the prospect folder [3] creates. The form of [5] is a delivery decision in [plans/engine-implementation-plan.md](plans/engine-implementation-plan.md).

## Handoffs

| From → to | What is handed over |
|---|---|
| 3 → 1, 2 | One prospect folder for each kept pick: exact company identity, UEN, website where found, and source evidence (a job ad or a dataset record) |
| 2 → 1 | `contacts.md`: every channel's routes and readiness, the Email and WhatsApp contacts lists (at most two each, most senior or most direct first) and typed LinkedIn lines. Collateral prep runs no contact search of its own |
| 2 → 4 | `contacts.md`: each route with provenance, published/inferred label, role, coverage and uncertainty, and channel readiness |
| 1 → 4 | Approved files in final sendable form, with no bracket placeholders such as `[Name]`, plus intended recipient and channel. An item sent as several messages (such as a WhatsApp) puts each message under its own heading, "Message 1", "Message 2" and so on in send order, naming any image that message carries; component 4 sends what the item shows. The email item puts each email under its own heading, "Email 1" and "Email 2" in send order, one per Email contacts line, naming its recipient, subject and image; Email 2 waits the lane's `follow_up_days`. With two WhatsApp contacts lines, the WhatsApp item puts each WhatsApp under its own heading, "WhatsApp 1" and "WhatsApp 2", naming its number and holding its Message headings; WhatsApp 2 waits the lane's `follow_up_days` |
| 4 → 6 | The send logs (who was messaged, when) and, per lane, `notify_to`, the angles in `lane.md` and `rotation-log.csv`; 6 reads them and reads the WhatsApp gateway for replies |
| 6 → human | One WhatsApp post per human reply to the lane's `notify_to` chat: the prospect, the reply, its class and a short chase draft that offers a no-charge 30-minute review; auto-replies are only counted, in the morning report. 6 posts and never reads the chat, and sends no reply |
| 4 → human | Send record: what went, to whom, when, result or error; and a WhatsApp report at 8:30 each morning to the report chat: places scheduled today, and yesterday's companies reached and emails and WhatsApps sent |

Build state, order and acceptance are in [plans/engine-implementation-plan.md](plans/engine-implementation-plan.md), not here.

## Where the rules come from

Skills read the business rules at run time from the workspace's `rules/` documents, and each lane's settings from its `lane.md`, found through `WORKSPACE_DIR` (see [data-boundary.md](data-boundary.md)). Changing what the engine says or does for a lane means editing those documents, not the skills or scripts.

Engine skills run only in a Claude Code session opened in this repository, which is where `.claude/skills/` and `WORKSPACE_DIR` load. A session opened on the workspace reads it, corrects facts and records approvals (`approvals.csv` keeps its own rule). The outreach-send skill records sends, including calls and resolved unknown sends, through its send log, which sets `sent`. Owner-reported outcomes (replied, meetings, closed) are recorded by the prospect-engine skill, through its write module.

## Workspace and lanes

Each business has one workspace, shared by its teams: `README.md`, `rules/`, `collateral/`, `lanes/`, `evidence/`, `working/`. A lane is one lead source and segment, in `lanes/<lane>/` (a lowercase hyphenated slug) holding `lane.md`, `prospects.csv`, `approvals.csv`, `reports/` (where the prospect engine also keeps its run record, `prospect-engine-workings.md`, and a handoff per run) and `prospects/<company>/`, plus the send logs (`sends-<channel>.csv`, add-only) and `send-queue.csv` (the send list: every approved item, planned by `Update-SendPlan` at 27 emails and WhatsApps a day for the business, at most 7 of them follow-ups, first contacts shared equally between lanes in the prospect engine's order, and portal items due after their company's first send; written only under the workspace's `send-queue.lock`), and the prospect engine's files: `prospect-log.csv` (add-only status history), `evidence.csv`, `match-answers.csv`, `unresolved-ads.csv`, `control-log.md`, `run-telemetry.csv` and `raw/` downloads; and the reply desk's `replies.csv`, `reply-pings.csv` and `do-not-contact.csv` (add-only, written only by the reply desk; the sender reads `do-not-contact.csv` and never sends to a number in any lane's file). Lanes share every workflow stage and differ only by `lane.md` and their lead source. `lane.md` holds the lane's settings (lead source, daily target, segment, and the prospect engine's `prospect-collection` block: collector, sources, search terms, refresh cadence, minimum requirements, staff limit, points, meeting target and daily target with their reasoning) and the rules that apply only to that lane: need and angle, the collateral items its first-contact pack uses, research signals, segment hypothesis and any open datasets for contact research. Rules shared by every lane, including each collateral item's definition, live in `rules/`. A business's `rules/` must hold approved business-model, sales-plan and messaging documents before the engine runs for it.

**One runner per lane.** Each lane is run by one user at a time. Only the agent writes the lane's CSVs, only for the lane it is running; people read them and ask the agent for changes. The prospect register and its log are written only through `scripts/prospect-engine/Register.psm1`, which the agent runs; the stage owner decides each change.

**Status.** `prospects.csv` has one row per company with a `status` column, and workflow state is shown only there, never by moving files. Main path, forward only: `found`, `qualified`, `selected`, `contacts-found`, `pack-ready`, `approved`, `sent`, `replied`, `meeting-booked`, `meeting-held`. Off the path: `not-qualified` (with its reasons; returns to `qualified` when they clear) and `closed` (final). Two returns are allowed: a pick the owner drops (from `selected` or `contacts-found`) goes back to `qualified`, and an approved pack with a rejected item goes back to `pack-ready`. The prospect engine sets `found` to `selected` and `not-qualified`; collateral-prep sets `pack-ready`; the agent sets `approved` from `approvals.csv`; component 4's send log sets `sent` on a prospect's first send (from `pack-ready` or `approved`); component 6 (the reply desk, `scripts/reply-desk/`) sets `replied` on a prospect's first human WhatsApp reply, with no positive flag; and the agent sets the later statuses, and a reply's positive flag, on the owner's word. Contact discovery does not change the status; the chain sets `contacts-found` after contact discovery writes `contacts.md`. Every change is appended to `prospect-log.csv`, from which the control log counts.

**Approvals.** `approvals.csv` is add-only. Each row records time, item, version, decision and an optional note; rows are never edited or deleted. An item's version is its file name plus a short hash of its contents. In a chain run the owner approves the whole review batch with one "yes", or "yes except" named items; the chain adds one row per approved item, after outreach-send copies each edited mailbox draft back to its outbox file. `scripts/chain/Chain.psm1` is the only writer of `approvals.csv`, `rotation-log.csv` and `chain-telemetry.csv`. Outside a chain run the agent first reads back the exact item and version, then adds one row.

**Adding a lane.** A lane is a lead source, a segment and a new `lane.md`, never a new engine.

1. Check demand in the lane's own source (for example, accounting or admin job ads for that segment) and save what you find in `evidence/`.
2. Don't open the lane if demand is weak, most companies are already in another lane, or the source lists named individuals. A missing phone or email in the raw source is not a bar when selection or contact discovery can find one.
3. Write the segment's selling case: its need, angles and evidence.
4. Create `lanes/<lane>/` and fill in `lane.md`, using an existing lane's `lane.md` as the pattern, including its `prospect-collection` block. A source the engine already collects needs no new script; a new source needs one collector in `scripts/prospect-engine/sources/`.
5. Set the daily target before the engine picks anyone, then run one prospect through the engine and check its pack (collateral-prep's pack check).

**Overlap.** When a lane run meets a company already in another lane (matched on confirmed UEN, otherwise on the exact source company name or the exact official ACRA name), the engine records the other lane on the row and the agent tells the user running the lane; the other lane is not changed. Within a lane, a likely match that is not a UEN match is one question to the runner, and the answer is stored in `match-answers.csv`. Each lane that finds a company works it, so a company can be contacted by more than one lane.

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
