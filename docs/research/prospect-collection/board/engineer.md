# Engineer's memo: prospect collection v1

**Verdict:** build small, boring and checkable. The report's own conclusion (files plus one small database, no CRM) is right for an IT team to inherit.

## Best practices for v1

- **Raw downloads stay untouched.** Save each government file as received, in a dated folder, with its source URL, licence and a content hash. Everything else is rebuilt from these, so a bug never costs data.
- **Re-runs are safe.** Running the same month twice must give the same result. Key every record on UEN plus source; update, never duplicate. A run that crashes halfway can simply be run again.
- **Merge on UEN only.** A shared UEN merges automatically. A name-only match is never merged; it goes to a short "please review" list for a person. One company, many evidence rows.
- **Tests on small fixtures.** Ten to twenty invented rows per source: a duplicate, a deregistered company, a bad UEN, a name-only near-match. Fixtures are made up, never real prospects. Tests plus `Invoke-LocalCI.ps1` gate every push.
- **No personal data in git.** Databases, downloads and exports live in the workspace, gitignored. Only code, fixtures and docs are committed. Director and sole-proprietor mobiles are flagged, not exported, until checked against the Do Not Call registry.
- **Telemetry per run.** One line appended to a run log: source, file hash, rows read, added, changed, rejected, duration, errors. The control log counts (targeted, researched, reached) are calculated from statuses, never typed.
- **Visible scoring.** A short points rule written in `lane.md`, not a model.

## Language

Use PowerShell 7, the house standard. It is enough for download, CSV and SQLite work, and the IT team already supports it. Do not keep two languages. Treat the existing Python script as zero: port it only if a task truly needs a Python library, and say why in writing.

## Do not build yet

- A MyCareersFuture crawler (terms unresolved; use manual capture).
- GeBIZ joins (no UEN, error-prone).
- Licence-expiry or tender "triggers" (unverified).
- A CRM, a web dashboard, machine-learning scoring, or automatic name-based matching.
- Scheduled jobs; run by hand until runs are boringly reliable.

## Build units, in order

Each unit is its own commit and pull request, with its tests.

1. **Workspace layout and run log.** Folders, gitignore rules, the run-log writer, and a setup check.
2. **Downloader.** Fetch one source (ACRA), save raw, hash it, skip if unchanged.
3. **Database and loader.** SQLite schema for company, evidence and status; idempotent ACRA load; fixtures and tests.
4. **BCA loaders.** Registered contractors, licensed builders, HDB renovators, each with attribution recorded.
5. **UEN merge and review list.** Auto-merge on UEN, name-only matches queued for a person, overlap flagged across lanes.
6. **Scoring and expiry.** The written points rule, stale-lead expiry, freshness.
7. **Lane export.** Write `prospects.csv` and the control-log counts from the database; the agent remains the only writer of lane CSVs.
8. **Job-portal manual capture.** A watchlist form, agency exclusion, ad expiry window.

Stop after unit 5 and let the owner review real output before going further.
