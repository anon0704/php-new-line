---
title: Prospect engine (component 3) - Plan
type: feat
date: 2026-10-22
topic: prospect-engine
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Prospect engine (component 3) - Plan

## Goal Capsule

- **Objective:** one shared engine that keeps every lane supplied with checked companies, picks who is worked next, hands each to components 1 and 2, and keeps each lane's register and control log against the meeting target.
- **Product authority:** the owner. Business rules stay in the workspace `rules/`; lane settings stay in each `lane.md`.
- **Means:** PowerShell 7 scripts plus one thin skill that runs them (KTD1, KTD2).
- **Stop conditions:** any change to the workspace needs the owner's approval and is never made by this build.
- **Execution:** one unit per commit, contractor lane first; the owner merges.
- **Open blockers:** none for planning. The two `rules/` amendments need owner approval before the engine runs on real data.

## Summary

One engine, used the same way by every lane. Each lane's `lane.md` holds its settings; the engine holds the method. The engine collects, identifies, removes duplicates, keeps evidence, ranks, picks the day's prospects and creates their folders. Each lane has one register (`prospects.csv`) with a history log, and a control log that counts every stage and projects progress against the meeting target. Scripts do the data work; nothing is sent, bought or replied to.

## Requirements

**The engine**
- R1. One engine serves every lane. A lane is a `lane.md`; a new source needs only a new collector.
- R2. A company has one identity: UEN, else the official ACRA name. For a job ad, the company is the hiring employer, never the recruiter.
- R3. Companies merge automatically only on matching UEN. Any other likely match is one question to the runner, asked once.
- R4. Every company keeps its evidence: source, date, link or record, and the open-data licence line where one applies.
- R5. A refresh never duplicates a company. A new signal (for example a new ad) is added to its evidence and can raise its rank; a lapsed signal never removes it.
- R6. A company must pass the lane's minimum requirements before it is offered; a failure is recorded with its reason and can clear on a later refresh.
- R7. Each day the engine picks the lane's daily target from the top of the ranked list, with a one-line reason each, confirmed without asking.
- R8. For each kept pick, the engine creates the prospect folder with identity and evidence, so components 1 and 2 do not identify the company again.
- R9. A company already in another lane is still worked; the overlap is recorded and the runner told.

**Register and control log**
- R10. Every lane's register uses one shared template: one row per company, one status at a time.
- R11. Statuses: `found`, `qualified`, `selected`, `pack-ready`, `approved`, `sent`, `replied` (positive or not), `meeting-booked`, `meeting-held`; plus `not-qualified` and `closed`.
- R12. The stage owner sets each status: the engine up to `selected`; collateral-prep `pack-ready`; the agent the rest on the owner's word until components 4 and 6 exist. People never edit the register.
- R13. Every status change is added to a history log that is never edited.
- R14. The control log shows per lane: how many reached each status, positive replies, meetings booked and held, and the pool still to contact. It is counted, never typed.
- R15. The control log projects when the pool will be contacted and how many meetings that pace should produce by the deadline, against the lane's meeting target. Rates are marked as estimates until real ones exist.

**Cost**
- R16. Scripts do the collecting, matching, data entry and counting. A model is used only for what a script cannot settle, on the cheapest capable model within the existing subscriptions; a stronger model only for summaries. No pay-per-use key.
- R17. Each run records its time, counts and model cost, and ends with a feedback note, as every component does.
- R20. A refresh runs only when it is due: the lane's newest download is older than its refresh cadence, or the runner asks for one anyway. When it is not due, the runner is told when it last ran and when it is next due, and the run goes on to the next job (usually the pick). Round 1 is the setup collection; later rounds top up.
- R22. Each new pick is shown to the owner with a digital presence score (website, LinkedIn, Facebook, Instagram: how many of four the company has), checked once per pick in one cheap batch. The score is a signal of openness to digital work and an AI pitch; it orders the picks and never disqualifies a company. Picks still waiting for their pack are reported as waiting, not as new picks.
- R21. A large download is saved straight to disk and checked as soon as it lands, so a bad file fails in seconds rather than after hours. The ACRA register is reused while it is under a month old.

**What each `lane.md` must hold**
- R18. A "Prospect collection" section: source and query, refresh cadence, minimum requirements, points rule, the lane's meeting target and daily target with their reasoning (estimates labelled). Changing a setting needs no engine change.
- R19. Configuring a lane is part of rolling out the engine. A lane is ready to run when its `prospect-collection` block is filled in, every figure in it carries its source or is marked as an estimate, and the owner has approved it. Until then the engine refuses to run that lane.

## Key Decisions

- One shared engine; lanes differ only by their `lane.md`. (session-settled: user-directed — chosen over lane-specific engines: architecture.md says a lane is never a new engine.)
- A lapsed signal never removes a company; a repeat signal ranks higher. (session-settled: user-directed — chosen over expiring a company with its ad.)
- Scripts do the data work; models only for leftovers, cheapest first. (session-settled: user-directed — chosen over agent-driven scraping: cost efficiency is a must. Basis: `docs/research/prospect-collection/sources/cursor-composer-cost-efficiency.md`.)
- The register and its history log are the single record; any working database is disposable and never a second record.

## Configuring a lane

Every lane, now and later, is configured the same way: one fenced block in its `lane.md`, under a "Prospect collection" heading, read by the engine as plain `key: value` lines (lists comma-separated).

| Key | Meaning |
|---|---|
| `collector` | Which collector reads the source (`contractors`, `mycareersfuture`) |
| `sources` | `name=id` per source (a data.gov.sg dataset id, or `api`) |
| `search_terms` | Job-ad lanes only: the searches to run |
| `refresh_days` | How often to refresh, from the nature of the source |
| `require` | Minimum requirements: `phone` (checked at collection when the source gives one), `website` (checked at selection) |
| `max_staff` | Leave out companies with more staff than this, where the source gives a staff count (for example MNCs) |
| `points` | Ranking factors in order: `datasets`, `grade`, `direct` (not a recruitment agency), `repeat`, `open_days` |
| `grade_order` | Contractor lanes only: grades from highest to lowest |
| `meeting_target` | This lane's share of the business meeting target |
| `daily_target` | Prospects picked per day |
| `sent_to_held_rate` | Estimated share of sends that become held meetings, replaced by actuals |
| `deadline` | The meeting-target deadline, from `rules/sales-plan.md` |
| `approved` | The owner's approval of this block (date and name); the engine refuses to run the lane without it (R19) |

Beside the block, a short "Why these numbers" paragraph gives the source or the estimate behind `meeting_target`, `daily_target`, `sent_to_held_rate` and `deadline`.

## First lane settings (to write into each `lane.md`, not engine rules)

- **job-portals:** MyCareersFuture by script, daily; accounting and bookkeeping roles; recruiter ads and any sector accepted. (session-settled: user-directed — the owner accepts the MyCareersFuture terms risk; collection stays low-rate.) Minimum: live in ACRA; website at selection. Points: repeat ad, then how long it has been open.
- **bca-contractors:** BCA registered contractors, BCA licensed builders and HDB renovation contractors from data.gov.sg by script, monthly; any grade. Minimum: live in ACRA, has a phone; website at selection. Points: on more lists, then grade. (session-settled: user-approved — minimum requirements as recommended.)
- Build and test the contractor lane first.

## Scope Boundaries

- **Out:** contact discovery, writing, sending, replies (components 1, 2, 4, 6); a CRM; machine-learned scoring; GeBIZ matching; a full-market scrape.

## Blast radius (documents that change)

| Document | Approval | What changes |
|---|---|---|
| `rules/sales-plan.md` | Owner | Lift the bans on automated refresh and recurring portal coverage for each lane's own sources and the ACRA check; selection points to each lane's minimum requirements and points rule. Bans on a second record and a full-market scrape stay |
| `rules/business-model.md` | Owner | Allow labelled estimate rates for targets and projection |
| Both `lane.md` files | Owner | Add the "Prospect collection" section |
| Both `prospects.csv` files and test prospect folders | Owner | Replaced by the shared template; test folders archived, not deleted |
| Workspace `README.md`, `CLAUDE.md` | Owner | New statuses; how outcomes are recorded |
| `docs/architecture.md` | Repo PR | Lane settings, register template and statuses, who sets each, overlap rule, handoff, "Adding a lane" |
| `docs/plans/engine-implementation-plan.md` | Repo PR | Row 3; "no universal register" clarified; collateral-prep stops identifying its own prospect |
| `docs/plans/contact-discovery-plan.md` | Repo PR | Starts from the engine's prospect folder |
| `.claude/skills/collateral-prep/SKILL.md` | Repo PR | Step 2 starts from the engine's folder; step 5 sets `pack-ready` through the engine |
| `.claude/skills/contact-discovery/SKILL.md` | Repo PR | Starts from the engine's folder; does not change status |
| `docs/data-boundary.md` | Repo PR | Where raw downloads, logs and any working database live |
| `scripts/` | Repo PR | New collectors and write scripts; test-round job-portal scripts replaced |
| `README.md`, `STRATEGY.md` | Repo PR | Component 3 status; metrics point at the control log |

## Deferred to planning

How, not what: register columns and file names; merge and skip mechanics; the exact projection formula; how a repost is recognised; employer names matching several ACRA records; how the website check finds a site; how approvals map to `approved`; where telemetry is written.

## Success Criteria

- The contractor lane runs from a fresh download to a ranked list and prospect folders, with no duplicates in a 50-company check.
- The owner reads per lane how many were contacted, the pool left, positive replies, meetings, and the projection against target, without counting by hand.
- A new lane on an existing source needs only a `lane.md`.

Product Contract preservation: unchanged except R20 and R21 (added on 2026-10-23 after round 2 testing) and R22 (the owner's request after round 3), each with the owner's go-ahead.

## Planning Contract

**Key Technical Decisions**
- KTD1. PowerShell 7 for every script, with plain test scripts in `tests/*.tests.ps1` (the local CI's discovery pattern). The test-round Python scripts are removed, not ported.
- KTD2. One skill, `.claude/skills/prospect-engine/SKILL.md`, tells the agent which script to run for each job (refresh, pick today's prospects, record an outcome, show the control log). The skill decides nothing a script can decide.
- KTD3. Lane settings are read from one fenced `prospect-collection` block of `key: value` lines inside the "Prospect collection" section of the lane's `lane.md`, so the owner edits plain text and the script reads it without guessing.
- KTD4. No database. The register (`prospects.csv`), the add-only log (`prospect-log.csv`), evidence (`evidence.csv`), match answers (`match-answers.csv`), unresolved ads (`unresolved-ads.csv`) and run telemetry (`run-telemetry.csv`) are CSV files in `lanes/<lane>/`; raw downloads go to `lanes/<lane>/raw/<source>/<date>.csv` with a content hash. ACRA is filtered to live entities into a local cache outside git. This meets the single-record decision with the fewest moving parts.
- KTD5. One write module, `scripts/prospect-engine/Register.psm1`, is the only code that writes the five lane files (the register, the log, evidence, match answers and unresolved ads); every status change goes through one function that checks the allowed move and appends the log row in the same call.
- KTD6. One collector per source under `scripts/prospect-engine/sources/`, each emitting the same evidence row (company key, UEN, name, source, date, record ID, phone, website, grade, licence line). The engine knows a lane only through its `lane.md`.
- KTD7. Model use is limited to two leftover jobs, run by the skill on the cheapest subagent tier and only for the day's picks or unresolved items: reading an employer from free ad text, and the presence check for the day's new picks (website and digital presence score, one batch). Scripts never call a model.
- KTD8. data.gov.sg and MyCareersFuture calls send a User-Agent, pause between calls and back off on HTTP 429; MyCareersFuture is queried by the lane's search terms only, at most once a day.

**Sequencing:** U1 to U7 make the contractor lane complete on fixtures; then U8 (job-portals), U9 (docs), U10 (skill); then U11 (configure both lanes, in the workspace, with the owner's approval). Then U12 (refresh only when due; downloads to disk) and U13 (digital presence at the pick), after U10 and U11, because they come from round 2 and 3 testing. U11 was done on 2026-10-23 except for the owner's `approved:` line in each lane.

## Implementation Units

- U1. **Register module.** Goal: the only writer of the lane files. Requirements: R3, R10-R13. Files: `scripts/prospect-engine/Register.psm1`, `tests/register.tests.ps1`. Approach: read the register; upsert a company by key; set a status (refuses a move R11-R12 do not allow, appends one log row); record a match answer; add or resolve an unresolved ad. Test scenarios: forward move accepted; backward move refused; `not-qualified` back to `qualified`; `closed` from any status; a log row for every change; UEN merge keeps one row. Verification: `pwsh -NoProfile -File tests/register.tests.ps1` passes.
- U2. **Lane settings reader.** Goal: read the `prospect-collection` block. Requirements: R1, R18. Files: `scripts/prospect-engine/LaneSettings.psm1`, `tests/lane-settings.tests.ps1`. Test scenarios: valid block parsed; a missing required key gives a plain error naming the key and file; unknown keys ignored. Verification: suite passes.
- U3. **data.gov.sg downloader.** Goal: fetch a dataset by ID into `raw/` with a hash, skipping unchanged files. Requirements: R4, R16. Files: `scripts/prospect-engine/sources/DataGovSg.psm1`, `tests/datagovsg.tests.ps1`. Approach: initiate-download, poll-download, fetch the CSV; pause between calls, back off on 429; store the licence attribution line beside the file. Test scenarios: unchanged hash skips; 429 then success; network mocked. Verification: suite passes.
- U4. **ACRA live check.** Goal: answer "is this UEN live" and "which live UEN has exactly this name". Requirements: R2, R6. Files: `scripts/prospect-engine/Acra.psm1`, `tests/acra.tests.ps1`. Approach: filter the ACRA download to live entities into a cache keyed by UEN and by cleaned name; exact match only; several matches become a runner question. Test scenarios: live, deregistered and unknown UEN; exact name with one, zero and two matches. Verification: suite passes.
- U5. **Contractor collector and refresh.** Goal: turn the BCA, licensed-builder and HDB files into evidence rows and refresh the register. Requirements: R4-R6, R9. Files: `scripts/prospect-engine/sources/Contractors.psm1`, `scripts/prospect-engine/Invoke-Refresh.ps1`, `tests/refresh.tests.ps1`. Approach: map each dataset's columns to the evidence row; refresh adds new companies as `found`, applies collection checks, updates last seen, adds evidence only for new signals, records overlap with other lanes. Test scenarios: a company in two datasets is one row with two evidence records; a second unchanged refresh adds nothing; a missing phone is `not-qualified` and clears when a phone appears; overlap noted. Verification: suite passes on invented fixtures.
- U6. **Ranking and daily picks.** Goal: pick the daily target with a reason each and create folders. Requirements: R7, R8. Files: `scripts/prospect-engine/Select-Prospects.ps1`, `tests/select.tests.ps1`. Approach: score `qualified` companies by the lane's points rule and take from the top; a company with no website is listed for the skill's website lookup before it is picked; each kept pick's folder gets `identity.md` and `evidence.md`. Test scenarios: order follows points; a skipped company sorts behind; folder created only for kept picks. Verification: suite passes.
- U7. **Control log.** Goal: counts and projection per lane. Requirements: R14, R15. Files: `scripts/prospect-engine/Show-ControlLog.ps1`, `tests/control-log.tests.ps1`. Approach: count from the log; project from actual `sent` pace when it exists, else the lane's daily target and labelled estimate rates from `lane.md`; print a short table and write `control-log.md` in the lane folder. Test scenarios: counts from a fixture log; projection with and without history. Verification: suite passes.
- U8. **MyCareersFuture collector.** Goal: the job-portals lane on the same engine. Requirements: R2, R3, R5, R9, R16. Files: `scripts/prospect-engine/sources/MyCareersFuture.psm1`, `tests/mcf.tests.ps1`; remove `scripts/sources/job-portals/`. Approach: query the lane's search terms; one evidence row per ad ID; employer from the ad's hiring-company field when present (field names confirmed against the live API on 2026-10-23: `hiringCompany`, `postedCompany`, `metadata.isPostedOnBehalf`, `metadata.newPostingDate`), else the ad goes to unresolved ads for the skill's model step; a new ad ID for a known company is a new signal. Test scenarios: same ad ID twice adds nothing; new ad ID adds evidence; recruiter ad with no employer goes to unresolved. Verification: suite passes on a recorded fixture response.
- U9. **Docs.** Goal: the repo documents match the engine. Files: `docs/architecture.md`, `docs/plans/engine-implementation-plan.md`, `docs/plans/contact-discovery-plan.md`, `docs/data-boundary.md`, `docs/setup.md`, `README.md`, `STRATEGY.md`, `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/contact-discovery/SKILL.md`. Approach: only the blast-radius rows. Verification: each changed sentence traces to a blast-radius row.
- U11. **Configure both lanes.** Goal: both lanes ready to run (R19). Files (workspace, owner approval): both `lane.md` files, the `rules/` amendments in the blast radius, the shared `prospects.csv` template, archive of the test prospect folders, workspace `README.md` and `CLAUDE.md`. Approach: write each lane's block and "Why these numbers" from the first lane settings and `rules/sales-plan.md`; the engine reads `deadline` from the block. Verification: `Read-LaneSettings` reads both blocks; review of every changed workspace document until clean.
- U10. **Skill.** Goal: one entry point for the runner. Requirements: R12, R16, R17. Files: `.claude/skills/prospect-engine/SKILL.md`, `references/telemetry.md`, `evals/`. Approach: jobs (refresh, pick, record an outcome on the owner's word, show the control log); the two model leftover jobs on the cheapest tier; per-run telemetry and feedback handoff like the other skills. Verification: read-through against R1-R18.
- U12. **Refresh only when due; save downloads to disk.** Goal: R20, R21 (found in round 2 testing on 2026-10-23: a refresh an hour after setup re-collected everything, and the 525 MB ACRA download took 1 h 48 min and was saved as numbers). Files: `scripts/prospect-engine/sources/DataGovSg.psm1`, `scripts/prospect-engine/Invoke-Refresh.ps1`, `.claude/skills/prospect-engine/SKILL.md`, `tests/datagovsg.tests.ps1`, `tests/refresh.tests.ps1`. Approach: `FileCaller` becomes `param($uri, $outFile)` and writes the body to a temporary file (default: the web request's own file output, long timeout); the file is hashed from disk, refused if its first line is not a CSV header, then renamed into place, and the old in-memory string and byte handling goes. A completed refresh writes `raw/last-refresh.txt`, so a refresh that fails after its downloads is still due. `Invoke-Refresh.ps1` gets `-CheckDue`, which returns `Due`, the last and the next due date (by calendar day) from that file, falling back to the newest download marker for a lane refreshed before it existed, without touching the ACRA cache or the network; a normal run that is not due returns the same and changes nothing; `-Force` refreshes anyway; `-AcraCache` is needed only for a run that refreshes. The skill calls `-CheckDue` first; when due, it refreshes the ACRA cache only if missing or at least a month old (whatever the lane's cadence), then runs the refresh. Test scenarios: a download is saved as the server's bytes; a non-CSV body is refused and leaves no file; unchanged content is skipped; a completed refresh records its date; due is counted in calendar days; a refresh inside the cadence returns not due and changes nothing; `-CheckDue` needs no cache; `-Force` refreshes; an old download is due. Verification: suites pass.
- U13. **Digital presence at the pick; honest pick report.** Goal: R22 (owner request after round 3 testing, 2026-10-23, which also showed 5 waiting picks reported as new). Files: `scripts/prospect-engine/Register.psm1` (a `digital` column, added to an older register on first use), `scripts/prospect-engine/Select-Prospects.ps1` (`AlreadySelected`, `Existing`, the score in `identity.md`), `.claude/skills/prospect-engine/SKILL.md` (the presence check replaces the website check: one cheapest-tier subagent per day's batch), `tests/select.tests.ps1`, `tests/register.tests.ps1`. Verification: suites pass; skill-creator evals pass.

## Verification Contract

- Each unit's suite: `pwsh -NoProfile -File tests/<name>.tests.ps1`.
- Before push: `pwsh -NoProfile -File <governance-repo>/scripts/Invoke-LocalCI.ps1 -Repo <repo-path>`.
- Tests use invented fixtures only. `.gitignore` excludes `*.csv` and `prospects/`, so fixtures use a `.fixture` extension under `tests/fixtures/`.

## Definition of Done

- Every unit's suite passes and local CI is green.
- The contractor lane runs end to end on fixtures: mocked download, refresh, picks with folders, control log.
- No abandoned code in the diff; `scripts/sources/job-portals/` removed.
- The PR body lists the owner actions (the workspace rows of the blast radius); none performed by this build.
