# Architect memo: component 3 (prospect collection and control log)

## 1. Boundaries

Component 3 owns four things: finding companies, giving each one a stable identity (UEN first, name only as a flagged repair), keeping the source evidence, and refreshing or expiring stale leads. It also owns the numbers: how many are targeted, researched, reached, replied and booked.

It does not own what happens next. Contacts belong to component 2, the selling case and pack to component 1, and sending to component 4. The only handoff out is the one in the architecture: one prospect folder with identity, UEN or domain, and the source evidence. Component 3 never reads contact files or drafts. It only reads the status those components cause.

## 2. Where data lives

The rule in `docs/data-boundary.md` is clear: prospect and personal data never go in the repo. So the repo holds only the collection scripts, the scorecard rules and the schema. The workspace holds every downloaded list, the identity store and the log.

The workspace sits on Google Drive. A SQLite file there can corrupt, because sync tools copy a file mid-write and make "conflicted copy" duplicates. My recommendation:

- Raw downloads and the lane CSVs stay as plain files in the workspace. CSVs are safe to sync.
- If a database is needed for identity and dedupe, keep it in a local, non-synced folder on the runner's machine. It can be rebuilt from the raw downloads, so nothing is lost if it dies. Publish the readable result back to the workspace as CSV.
- The architecture already says one runner per lane, which fits a single local database well.

## 3. How the log fits what exists

Do not add a second status system. `prospects.csv` `status` stays the only record of where a company is. The control counts are calculated from it, never typed: targeted = all rows, researched = past `candidate`, reached = `sent`, replied = `replied`.

Two gaps. First, "meetings" has no status value. Add it as a column or an add-only events file, not a new status. Second, `status` shows only the current state, so history is lost. A small add-only `events.csv` (time, company, old status, new status), modelled on `approvals.csv`, gives dated counts. `approvals.csv` is untouched: approvals are decisions, events are facts.

## 4. Three decisions for the owner

1. **Job-portal sourcing.** MyCareersFuture's terms may forbid scraping. Recommendation: manual or assisted capture only until the terms are read in a browser or WSG confirms in writing. Contractor lane first, since it uses licensed open data.
2. **Database or plain files.** Recommendation: CSVs in the workspace plus a rebuildable local SQLite file kept off Google Drive. Alternative: CSVs only, accepting hand-fixed duplicates after the second monthly refresh.
3. **Meetings and the event file.** Recommendation: add `events.csv` and a meetings count, with the counting rule taken from `rules/sales-plan.md` and not restated here. Alternative: a snapshot count only, with no history.
