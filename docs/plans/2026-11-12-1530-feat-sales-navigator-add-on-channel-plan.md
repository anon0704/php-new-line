---
title: Sales Navigator as an add-on channel on the existing lanes - Plan
type: feat
date: 2026-11-12
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
status: built-in-pr; scheduled-task change awaits owner approval
---

## Goal Capsule

**Objective:** Make LinkedIn a working first-contact channel that rides on every chain run of job-portals and bca-contractors, sent by Claude in Chrome at a human pace, using Sales Navigator's lists to find and track people. Zero LinkedIn sends exist today; 10 items are built and approved.

**Means:** Reuse what PR #74 and PR #83 built (contact-discovery 2d, collateral items, outreach-send "Send LinkedIn items", chain-run approval). Add only: lane switch-on for bca-contractors, list operations in the sales-navigator skill, a pacing and ramp rule for the Chrome sender, and a schedule. No new engine, no new lane.

**Product authority:** Letitia. Her decisions this session: the agent keeps sending in Chrome, each send paced like a person; Sales Navigator is an add-on channel to the existing lanes (research already done there is kept); a Sales Navigator lane for new audiences comes later, after the add-on works; lean, no new engine.

**Open blockers:** the decisions in "Decisions for the owner".

## Product Contract

### Summary

Each prospect the lane already researched gets its people found in Sales Navigator (already how contact-discovery works when `lane.md` says `sales_navigator: yes`). Each person found is also saved to one Sales Navigator lead list per lane, so the owner can open the list and see everyone the engine is reaching. Approved LinkedIn items are sent one at a time in Chrome on a slow, random schedule inside the account limits, after a two-week ramp.

### What Sales Navigator is built for (research)

Evidence file: `sales-navigator-official-use.md` in the shared notes folder, plus `docs/research/sales-navigator/report.md`. [O] = LinkedIn's own help page, [E] = estimate from third parties.

- Built to find and organise leads, then message one person at a time. No bulk InMail, no CSV export, no CSV upload on Core [O]. "Mass outreach" is not a feature of any tier.
- Search returns at most 2,500 leads (100 pages of 25) and 1,000 accounts [O]. A custom lead list holds up to 1,000 leads, 10,000 saved leads in total [O]. Up to 50 saved lead searches and 50 saved account searches, with weekly email alerts [O]. Saving is one page of 25 at a time [O].
- Lead search can filter by account list [O]; the Core-edition status of each filter is not stated [O]. Verify in the first session.
- InMail: 50 credits a month on Core, 200-character subject, 1,900-character body; a credit comes back when the recipient replies within 90 days [O]. Open Profile members can be messaged free [O]; there is no Open Profile filter, only a label on the profile or list row [E].
- No official weekly invitation cap and no official recommended volumes; community figure about 100 invitations a week, Sales Navigator uplift unconfirmed [E]. A monthly commercial-use search and view limit exists on LinkedIn, number unpublished, raised not removed by Sales Navigator; a daily profile-view limit for non-connections exists, number unpublished [O].
- LinkedIn's help pages and User Agreement 8.2 ban bots and automation that message or connect, and a Chrome-driven agent very likely falls under it [O]. The penalty is a restricted or closed account, temporary at first and re-enabled if the software stops; a second review can be requested [O]. A restriction would take Sales Navigator use with it. The owner has accepted this risk for Chrome sending (decision-log 2026-11-10-01); this plan lowers it by pace, not by removing it.

### Key Decisions

- **KD1 Add-on channel, not a new lane.** Job-portals and bca-contractors keep their prospects, research and packs. Sales Navigator is `sales_navigator: yes` in the lane's `lane.md`. A Sales Navigator lane for new audiences (saved lead searches as its lead source, a `lane.md`, no new engine) is a later plan, started once real sends and replies exist.
- **KD2 Per-prospect search stays; lists add tracking and one-pass lookup.** The prospect list comes from the lane, so people are found company by company in `find people`. After a batch, the agent saves the picked people to the lane's lead list. A saved account list per lane plus a lead search filtered by that list shows all of a batch's people on one results page; use it only if the first session confirms the filter works on Core.
- **KD3 Human-paced Chrome sending.** Sends are spread across the working window with random gaps and random daily quantity, below the account limits, ramping up. Any warning, CAPTCHA or forced logout stops LinkedIn in every lane (already built).
- **KD4 Owner reviews in two places.** The existing hook review batch (what will be sent) and the lane's Sales Navigator lead list (who is being reached), which she can open any time.

### Requirements

- **R1** `lanes/bca-contractors/lane.md` gains `sales_navigator: yes` and `linkedin_roles`; its LinkedIn pack item moves from connection note only to the typed items the shared rule gives (Open Profile message, one InMail per company to the most senior non-Open decision-maker, otherwise a note). Pending decision D2.
- **R2** The sales-navigator skill gains one operation, `save to list`: input list name and profile URLs; creates the list if absent; returns saved count. Never picks people (the caller does).
- **R3** Contact-discovery 2d calls `save to list` after writing the LinkedIn lines, naming the lane's list. The skill states no lane name; the list name comes from `lane.md` (`sn_list: <name>`).
- **R4** Outreach-send's LinkedIn step replaces the fixed gap text with the pacing rule: daily quantity drawn at random inside the ramp, gaps drawn at random inside `linkedin_gap_minutes`, order shuffled across prospects, never two items to the same company back to back, nothing outside `linkedin_window`. `Test-Sendable` still enforces the hard limits.
- **R5** Ramp lives in `rules/sales-plan.md` as one setting, `linkedin_ramp`: week 1 up to 3 a day, week 2 up to 5, then the `linkedin_messages_day` / `linkedin_requests_day` limits. Estimates until real use shows a warning or not.
- **R6** A schedule runs the sender (see D3). Existing `linkedin-send-weekdays` at 10:00 is not recreated.
- **R7** The first session after approval is a read-only verification session with no sends (U1), and the first send is one item watched by the owner (U6).

### Pacing design (estimates; LinkedIn publishes no caps)

| Item | Setting | Basis |
|---|---|---|
| Account limits already set | 8 messages/day, 10 requests/day, 35/50 per week, 09:30-18:00, gap 6-30 min | rules/sales-plan.md; below the community weekly figure of about 100 [E] |
| Week 1 | 3 items a day on 3 or 4 days | New automation on an account with no sending history is the riskiest moment; this is a judgment, not a sourced figure |
| Week 2 | 5 a day | same |
| Week 3 onward | up to the account limits | same |
| Pace inside a day | random gap 6-30 min, random order, no two to one company in a row, no sends at the window edges | mimics a person; also the existing `Test-Sendable` gap |
| Profile opens | at most 60 a day (existing) | LinkedIn's own daily view limit is unpublished [O] |
| Credits | 50 a month; unused credits roll over up to 150 | [O]; renewal 10 Dec |

### Scope Boundaries

- Not in this plan: a Sales Navigator lane, saved-lead-search alerts as a lead source, exporting or scraping lists, third-party enrichment tools, replying to LinkedIn messages.
- No LinkedIn send happens during the build; stub senders only, as in PR #74.

### Success Criteria

- By 10 Dec at least 30 of the 50 credits used or planned, 20+ Open Profile messages sent, and no LinkedIn warning. The replied/meeting counts feed the 7 Dec renewal report (already built).

### Decisions for the owner

- **D1 Chrome sending stays (already your decision).** Residual risk: the account is restricted. Recommendation: keep, with the ramp. Alternative: you click send on InMails only.
- **D2 Switch bca-contractors on now (recommended)** or after job-portals' first sends work.
- **D3 Schedule.** Recommended: replace the single 10:00 task with four weekday triggers (10:00, 12:00, 14:30, 16:30); each sends at most one or two items, as `Test-Sendable` allows, so gaps and the daily random quantity come from the log, not from a session sleeping. Creating or changing a scheduled task needs your approval. Alternative: keep one 10:00 session that waits between sends (simpler, but a long session).
- **D4 Ramp numbers** above (3, then 5, then limits). Recommendation: accept.
- **D5 Lists.** Recommendation: one custom lead list per lane (`PHP job-portals`, `PHP bca-contractors`), under 1,000 each, named in `lane.md`.

## Planning Contract

### Implementation Units

- **U1 Verify in the interface, no sends.** Read-only Chrome session in Sales Navigator: which lead and account filters exist on Core; whether lead search accepts an account list filter; whether the Open Profile label shows in the list row; account headcount of people without company pages; the "hiring on LinkedIn" account filter; how list saving works; credits left; confirm the 4 open items U1-U4 in `docs/research/sales-navigator/report.md`. Output: the skill's "Learned" lines and a one-page note. Verification: note lists each item answered or not found.
- **U2 sales-navigator skill: `save to list`.** Through skill-creator. Files: `.claude/skills/sales-navigator/SKILL.md`. Replace or add text only; no lane names. Proof: eval and grep for lane names.
- **U3 contact-discovery 2d: save the picked people.** Files: `.claude/skills/contact-discovery/SKILL.md`; `sn_list` read from `lane.md`. Proof: eval on a fixture prospect.
- **U4 Pacing text in outreach-send.** Files: `.claude/skills/outreach-send/SKILL.md` (step 4 of "Send LinkedIn items"), `rules/sales-plan.md` (`linkedin_ramp`, in the workspace). If the ramp is to be enforced by `Test-Sendable`, add the setting read to `scripts/outreach-send/SendLog.psm1` with a Pester test; otherwise the skill applies it. Recommendation: enforce in the script (the same-day count by week since first send is one date comparison).
- **U5 Lane files.** Workspace `lanes/bca-contractors/lane.md` (R1), `lanes/job-portals/lane.md` and bca `sn_list`. Workspace edits, not engine commits.
- **U6 Schedule and first send.** Per D3, after the owner's approval. First run: one item, owner watching, then the next weekday's scheduled run; read the morning report and log.
- Sequence: U1, then U2 and U4 in parallel, then U3 and U5, then U6.

### Review rules (AGENTS.md)

Each engine change (U2-U4) gets two independent reviewers per round: one for lane-specific content only in `lane.md`, one for each engine staying in its own job. Fixes replace or remove text; word and line counts against `main` hold or fall.

### Verification Contract

- `pwsh -NoProfile -File tests/send-log.tests.ps1` for U4; the two-lane run `tests/two-lane.tests.ps1` stays green.
- Local gate before push: `Invoke-LocalCI.ps1`.
- No real LinkedIn, WhatsApp or Telegram send during the build.

### Definition of Done

Each unit committed alone; one PR; the 10 built items sent over the ramp or held with a stated reason; the Sales Navigator lead list per lane opens and matches the contacts files; no prospect data in the repo.
