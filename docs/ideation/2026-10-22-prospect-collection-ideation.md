---
date: 2026-10-22
topic: prospect collection (component 3) and per-lane control log
grounding: docs/research/prospect-collection/report.md; docs/research/prospect-collection/board/
---

# Ideation: prospect collection and the control log

## Grounding context

Component 3 is built from scratch; existing lane data and scripts were test rounds. Research and a four-member board (architect, solutions, engineer, delivery) agree: build the contractor lane first from data.gov.sg open data; keep the job-portals lane manual until the MyCareersFuture terms are confirmed; merge automatically only on UEN; rank with a visible points rule; raw downloads unchanged, a small local database kept off Google Drive, CSVs in the workspace; the control log is counted from statuses.

44 raw ideas from five lenses were merged to 16 and checked by a fresh-context verifier. Seven survive.

## Ranked ideas

### 1. Count the job-ad pool for one week before building that lane
The runner captures every accounting-role ad from a real employer (not an agency) for one week. Under about 25 qualifying employers a week, 5 a day cannot hold, and the lane's target or source has to change. Make this the standard first step for any new lane.
- **Basis:** board/solutions.md ("If under 25 a week, 5 a day will not hold"); architecture.md "Adding a lane", step 1.
- **Why:** it is the single biggest unknown, and it costs a week, not a build.

### 2. Contractor lane as a ready queue the owner never has to fill
Each month the system downloads the BCA, licensed-builder, HDB and ACRA lists, merges by UEN, filters and scores, and leaves a ranked queue. The person only takes today's 5, answers name-match questions and approves sends.
- **Basis:** solutions.md ("fully automated download"); report C4.
- **Caveat:** BCA's update rhythm is unknown (last 12 Jan 2026).

### 3. A short, capped name-match question list with answers remembered
Only ask about name-only matches that would change today's 5 or flag an overlap, as one yes/no with both records shown. Store each answer permanently so a monthly refresh never asks it again. Never auto-merge.
- **Basis:** engineer.md review list; report C5; library name-authority practice.
- **Why:** this is the owner's main recurring chore; left open it grows every month.

### 4. Compliance checks block a row before it is ever scored
Hard filters run first: company live, has a mobile, right grade. A row with no licence line, or a sole-proprietor or director mobile not yet checked against the DNC registry, shows "blocked: DNC pending" and cannot reach today's 5. The DNC check itself stays a human step in v1.
- **Basis:** delivery.md gate 4; engineer.md DNC flag; report C7.

### 5. Control log counted from an add-only events file, with reasons
Every status change and every meeting is appended to `events.csv`, like `approvals.csv`. The log shows targeted, researched, reached, replied and meetings per lane, why companies dropped out (agency, deregistered, no mobile, DNC), and human minutes per run. A check flags counts that disagree with `prospects.csv`. The database can be deleted and rebuilt from raw downloads plus this file.
- **Basis:** architect.md events.csv and SQLite-off-Drive; STRATEGY.md human-time metric; delivery.md done measures.
- **Note:** an approval is not a send; "reached" must be defined from sends.

### 6. Visible scorecard in lane.md, with a reason line and logged overrides
Each lane's points table lives in its `lane.md`. Every pick shows one line such as "grade A2, licence expires in 60 days, also on the builders list". When the owner swaps one out, the agent logs her reason; those overrides become the first outcome data. Appearing in another lane can add points but never locks a company.
- **Basis:** report C6; engineer.md; architecture.md overlap rule.

### 7. One-step job-ad capture, plus a decision on what happens if WSG says no
The runner saves only the ad link or text; the agent fills in employer, UEN, agency check and expiry. An agency is judged once and remembered. Decide now: if WSG refuses even assisted capture, find hiring evidence elsewhere (company careers pages) or close the lane openly.
- **Basis:** report C2, C3; solutions.md assisted capture.

## Rejection summary

| Idea | Reason |
|---|---|
| Lanes defined by buyer need, not source | Conflicts with the settled lane definition in architecture.md |
| Rebuildable ledger as its own item | Restates the architect and engineer memos; folded into 5 |
| Readiness before rank | Duplicates 4 and expiry |
| Score job ads on duty specificity | No evidence; edges toward unverified scoring |
| Overlap as its own idea | Folded into 6 |
| 25 a week instead of 5 a day | A lane-settings choice; covered by 1 |
| Lane-neutral evidence schema up front | Speculative before a second lane exists; write the checklist after the contractor lane |
| Per-source expiry with re-check | Sound but an owner setting, not a direction; carry into brainstorm (window per lane, keep vs delete) |
