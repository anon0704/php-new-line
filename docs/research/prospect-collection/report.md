# Prospect collection (component 3): research report

As of 2026-10-22. Research, not legal advice.

## Scope of this study

Component 3 is built from scratch. Existing lane CSVs and `scripts/sources/job-portals/` were test rounds for other components and are treated as zero. The component has to collect companies for each lane, give each one stable identity, remove duplicates, keep the evidence, refresh and expire stale leads, rank the work, and hold a per-lane control log (targeted, researched, reached, replied, meetings).

Lanes: **job-portals** (Singapore employers advertising accounting roles) and **bca-contractors** (BCA registered contractors, BCA licensed builders, HDB renovation contractors).

## Method and lanes

| Lane | Route | Raw output |
|---|---|---|
| A | Claude subagent: academic and published research | [sources/task-a-academic.md](sources/task-a-academic.md) |
| B | Claude subagent: Hacker News, GitHub, Reddit | [sources/task-b-community.md](sources/task-b-community.md) |
| C | Claude subagent: Singapore official sources | [sources/task-c-singapore.md](sources/task-c-singapore.md) |
| D | Cursor, Grok 4.7 High, same brief ([prompt.md](prompt.md)) | [sources/cursor-grok-4.7-high.md](sources/cursor-grok-4.7-high.md) |
| E | Cursor, Composer 2.5, same brief | [sources/cursor-composer-2.5.md](sources/cursor-composer-2.5.md) |
| F | Cursor, Gemini 4 Argon High, same brief | [sources/cursor-gemini-4-argon-high.md](sources/cursor-gemini-4-argon-high.md) |

Model reports are leads, not proof. Claims below are marked by how they are supported. **Process gap:** the deep-research skill's record scripts (`research_assets.py`, `provider_runs.py`) fail on Windows (`fcntl` missing), so no `study.json`, source ledger or catalog entry was produced; the raw outputs above are kept unedited instead.

## Findings

### C1. A job ad shows hiring, not intent to buy outsourced accounting. Confidence: high.
Peer-reviewed work links job postings to later firm growth and performance (Gutiérrez et al., *Management Science*, 2020, doi.org/10.1287/mnsc.2019.3450; Chen and Li, *Review of Accounting Studies*, 2023). No study tests a bookkeeping ad as a predictor of buying an external accounting service (lanes A, D, E, F all report none). Practitioner guides read a bookkeeping hire as a firm bringing work in-house (lane D). The existing `lane.md` already says this; the research confirms it.

### C2. The biggest job-lane failure is agencies and stale ads. Confidence: medium.
Scraped "companies hiring" lists are often recruitment agencies, not the employer (r/ColdEmailMasters, 11 Dec 2024, surfaced by lanes D and F). Ads can be stale or "ghost" listings (HN, surfaced by lanes E and F). Fix: exclude agencies and ads posted on behalf of unnamed clients, and expire ads after a fixed window.

### C3. MyCareersFuture scraping is not clearly permitted. Confidence: medium (terms text not opened directly).
Lane C could not read the terms pages (JavaScript site). Lanes E and F report that WSG's employer terms of use forbid caching into a retrieval system and access outside the front end, and lane F reports the Copyright Act 2021 computational-analysis exception does not cover access that breaches terms. No official feed was found. All four lanes that addressed it recommend not building a crawler for v1. **Open action:** read the terms in a browser, or ask WSG in writing.

### C4. The contractor lane can be built entirely from licensed open data. Confidence: high.
BCA registered contractors (about 24,000 rows, includes UEN, workhead, grade, expiry, phone), BCA licensed builders and HDB renovation contractors (about 2,700 rows with email) are on data.gov.sg under the Singapore Open Data Licence v1.0: commercial use allowed, attribution required, no rights over personal data (lane C, opened). ACRA's entity dataset (about 2.1 million rows, monthly, UEN, name, status, address, no contacts) gives the official name and live/deregistered status (lane C, opened; updated 14 Oct 2026). The BCA file was last updated 12 Jan 2026, frequency not stated.

### C5. Match on UEN only; send name-only matches to a person. Confidence: high.
Record-linkage practice (Fellegi and Sunter 1969; statistical-agency business registers) uses the unique ID for automatic merges and name/address matching as a reviewed repair step (lanes A, D, F). One company has many registrations (several BCA workheads), so store one company and many evidence rows. GeBIZ awards have no UEN (lane C), so name joins are error-prone and should wait.

### C6. Rank with a visible points rule, not a model. Confidence: high.
Machine-learning lead scoring needs a history of won and lost deals (Frontiers in AI 2025, lane A; PMC lead-scoring review, lane F). PHP has none for cold outreach. All model lanes recommend a short, written scorecard: role and freshness for job ads; grade, licence expiry and "on a second list" for contractors.

### C7. Contact compliance depends on the channel and the number. Confidence: medium.
The PDPC Do Not Call guidelines (rev. 1 Feb 2021, opened by lane C) exclude a message sent to an organisation for its own business purposes. That is lost if the pitch turns personal. Sole-proprietor and director mobiles are a grey area: check them against the DNC registry. The Spam Control Act covers bulk email (unsubscribe line; no harvested addresses), per lanes D, E and F. Have a Singapore lawyer check this before scaling.

### C8. Files plus one small database; no CRM in v1. Confidence: medium.
Community and model lanes agree: a spreadsheet alone breaks at the second monthly refresh (same UEN in three sources, "last seen" by hand); a CRM is overkill and fields stop being filled. Composer, Gemini and Grok all independently recommend raw downloads kept unchanged, SQLite for identity and status, and a simple view (sheet or local page) for the runner, with the control log calculated from statuses rather than typed.

## Where the lanes disagree

- **Job lane:** Grok says keep it manual (a watchlist the runner fills). Gemini allows a low-rate daily query. Composer assumes a fetcher with an agreed subset. Decided by C3: until the terms allow it, manual or assisted capture.
- **Cross-lane ownership:** Gemini wants one lane to "lock" a company. Your architecture says each lane works a company it finds and flags the overlap. This is a business decision, already made; keep it.
- **Contractor triggers:** Gemini proposes licence-expiry timing and GeBIZ wins as triggers. Not verified; worth testing, not building first.

## Unknowns

MyCareersFuture terms and robots.txt (full text); data.gov.sg API rate limits; BCA dataset update frequency; latest DNC revision; whether contractor licence-expiry timing matters to buying.
