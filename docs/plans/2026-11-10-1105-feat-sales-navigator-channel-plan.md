---
title: Sales Navigator as a LinkedIn channel for the job-portals lane - Plan
type: feat
date: 2026-11-10
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

## Goal Capsule

**Objective:** Every job-portal prospect the engine picks gets reached on LinkedIn through Sales Navigator, using the paid month's 50 InMail credits and free Open Profile messages, so the subscription earns replies toward the lane's 4 meetings by 2027-01-06.

**Means:** Sales Navigator becomes a channel inside the existing stages (contact discovery, collateral prep, outreach-send, chain-run), switched on in the job-portals `lane.md`; no new engine.

**Product authority:** Letitia (operator); Eric approved Sales Navigator for non-builder prospects in the Robins group, 30 Oct 2026. Research: `docs/research/sales-navigator/report.md`. Decision: workspace `evidence/decision-log.md` 2026-11-10-01.

**Open blockers:** none.

## Product Contract

### Summary

Contact discovery finds each job-portal prospect's people in Sales Navigator and marks each LinkedIn contacts line InMail, Open Profile or connection note. Collateral prep drafts one item per line. The chain run's review batch shows them; after the operator's yes, outreach-send sends them from the PHP Letitia account in Chrome within the account settings in `rules/sales-plan.md` and logs each one. bca-contractors keeps its LinkedIn connection notes without Sales Navigator; its notes count against the same account settings.

### Problem Frame

Without changes the paid InMail credits go unused. The Robins group (30 Oct) asked for LinkedIn to reach more than the owner (HR, CFO, FC) at non-builder firms, with each message tailored and vetted.

### Key Decisions

- **KD1 Channel, not lead source.** Sales Navigator reaches prospects the job-portals lane already picked; it does not feed a new lane.
- **KD2 Who gets what.** Rules in `rules/sales-plan.md`, Outreach compliance, LinkedIn: Open Profiles get a free message, the most senior non-Open decision-maker one InMail, other non-Open people a connection note.
- **KD3 The agent sends.** Workspace decision 2026-11-10-01.
- **KD4 One account cap.** The `linkedin_*` settings in `rules/sales-plan.md` cover every lane's LinkedIn sends and replace `linkedin_notes_per_month` and `linkedin_notes_day` in every `lane.md`.
- **KD5 App session first.** LinkedIn sends run inside an open app session; a scheduled LinkedIn task comes only after one tested run.

### Requirements

- **R1** A lane uses Sales Navigator only when its `lane.md` says `sales_navigator: yes` and lists `linkedin_roles` (whom to reach, in priority order) and its pack list names the LinkedIn message. job-portals gets all three, and every `lane.md` drops `linkedin_notes_per_month` and `linkedin_notes_day`.
- **R1a** A general `sales-navigator` operator skill, built with skill-creator, works Sales Navigator for contact discovery (find people, Open Profile check) and outreach-send (send one approved item, read credits left). It never picks prospects or recipients, chooses an angle, writes text or counts sends, keeps its daily profile-view count under the `rules/sales-plan.md` limit, and keeps a "Learned" section each session updates.
- **R2** Contact discovery writes one LinkedIn contacts line per person it picks under `linkedin_roles` and KD2: profile URL, role, seniority, Open or not, and the type (InMail, Open Profile message, connection note).
- **R4** Collateral prep drafts one item per LinkedIn contacts line, of that line's type, to the `rules/messaging.md` definitions, naming the recipient and type.
- **R6** Outreach-send logs each LinkedIn send to `sends-linkedin.csv` as its own send, keyed by prospect and profile URL, with type and credits left; the duplicate and open-send checks work per recipient, and `Test-Sendable` enforces the KD4 settings, window and gap from the log.
- **R6a** The chain run's review batch lists each LinkedIn item, and after yes outreach-send sends approved ones one at a time in the app session.
- **R7** Outreach-send refuses an InMail when the last credits-left reading is 0 or the prospect already got one. The item is then held and reported; outreach-send never changes its type or wording.
- **R8** On a stop signal named in `rules/sales-plan.md` the agent logs the LinkedIn send as `unknown`, which stops linkedin in every lane until the operator resolves it, and tells her on WhatsApp.
- **R9** Outreach-send's morning report shows LinkedIn sends and the last credits-left reading.
- **R10** Prospect-engine records a reply as LinkedIn when the operator reports one so; on her request it produces the renewal report (credits used against the `lane.md` credit allowance for its subscription window, LinkedIn replies, meetings). job-portals `lane.md` holds the allowance and window. The 7 Dec 2026 Todoist task is set once after the operator's yes; the Telegram reminder rides the existing timeout-ping task (KTD4).

### Scope Boundaries

- Not in scope: Sales Navigator as a lead source; Sales Navigator for bca-contractors; replying to LinkedIn messages; CRM sync and exports (not in Core).

### Success Criteria

- By the 7 Dec report, at least 40 of the 50 credits for 10 Nov-10 Dec are used, with no LinkedIn restriction.

### Requirement traceability

Each requirement passes its proof before the PR opens. "Two-lane run" is one chain run on a test workspace with job-portals switched on and bca-contractors off; it passes only if every stage's output matches its lane's `lane.md`.

| Req | Owner | Proof |
|---|---|---|
| R1 | lane.md; every stage | Two-lane run: only job-portals gets Sales Navigator lines and LinkedIn messages |
| R1a | sales-navigator skill | skill-creator eval; grep shows no lane name or message text in the skill; stops at the view limit |
| R2 | contact-discovery | Eval on one prospect: lines carry all fields and KD2 types |
| R4 | collateral-prep | Pack check fails a pack missing a line's item or over a length limit |
| R6 | outreach-send scripts | Pester: per-recipient duplicate check, each `linkedin_*` message, request, window and gap setting, type and credits-left columns written and read back, bca and job-portals counted together |
| R6a | chain-run, outreach-send | Two-lane run: review batch lists the LinkedIn items; after yes each is sent one at a time and logged |
| R7 | outreach-send scripts | Pester: InMail refused at 0 credits and on a second InMail to the same prospect; item unchanged |
| R8 | outreach-send | Pester: an `unknown` LinkedIn send blocks the channel in every lane until resolved (U1); U8 eval for the stop-signal path |
| R9 | outreach-send (morning report) | Pester: report shows LinkedIn count and credits left |
| R10 | prospect-engine, outreach-send | Pester: control log renewal figures from logs (U10); dated reminder pinged once (U3); U10 eval for reply recording |

### Outstanding Questions

- **Q1 (planning)** Which Sales Navigator filters and Open Profile check work in practice; confirm in the first session (research U1-U4).

## Planning Contract

### Key Technical Decisions

- KTD1. Each LinkedIn item is its own outbox file, `outbox/linkedin-<type>-<n>.txt` with `<type>` one of `inmail`, `open`, `note`; `Get-SendPart` treats linkedin like email and WhatsApp, so the leaf name tells sends apart and the type needs no new log column. Governs R4, R6.
- KTD2. The sender's return string `credits-left: <n>` is logged in the existing `error` column on a sent row; R7 and R9 read the latest one across lanes. No column is added, so existing logs stay readable. Governs R6, R7, R9.
- KTD3. `Get-LinkedInSettings` reads the `linkedin_*` settings from the workspace `rules/sales-plan.md` with the same `key: value` pattern `lane.md` uses; a missing setting means no limit. `Get-LinkedInMonthly` and the `linkedin_notes_day` check are removed. Governs R1, R6. (session-settled: user-approved — chosen over per-lane caps: one LinkedIn account)
- KTD4. The 7 Dec reminder is a `reminder: 2026-12-07 <text>` line in job-portals `lane.md`; the existing hourly timeout-ping task sends it to Telegram once on that date and stamps a `reminder-sent` file in the workspace, as `Set-LastRun` does. No new scheduled task. Governs R10.
- KTD5. A LinkedIn reply is recorded with `Set-ProspectStatus -To replied -Reason linkedin`; the renewal report counts those. Governs R10.

### Sequencing

U1 then U2, U3 and U10 (scripts, each with tests), U4 (lane files), then U5-U8 (skills, each through skill-creator), then U9 (two-lane run).

## Implementation Units

- U1. **Send log: LinkedIn per recipient, account settings, InMail rules, stop across lanes.** Requirements R1, R6, R7, R8. Files: `scripts/outreach-send/SendLog.psm1`, `tests/send-log.tests.ps1`. Approach: KTD1-KTD3; `Test-Sendable` for linkedin counts today's and this week's attempts across lanes by type (`note` is a request, others messages), refuses outside the window or inside the gap after the last attempt, refuses `inmail` when the latest `credits-left` is 0 or the prospect has an inmail row not failed, and refuses while any lane has an open linkedin send. Tests: each setting at its limit; window; gap; bca and job-portals counted together; per-recipient duplicate; second InMail to a prospect; credits 0; unknown in one lane blocks the other. Verification: `pwsh -NoProfile -File tests/send-log.tests.ps1`.
- U2. **Morning report shows LinkedIn.** R9. Files: `scripts/outreach-send/MorningReport.psm1`, `tests/morning-report.tests.ps1`. Approach: add yesterday's LinkedIn sends and the latest credits-left to the report line. Tests: report text carries both; no LinkedIn rows means no LinkedIn line.
- U3. **Dated reminder on the ping task.** R10. Files: `scripts/outreach-send/TimeoutPings.psm1`, `tests/timeout-pings.tests.ps1`. Approach: KTD4; the reminder check runs before the no-open-sends early return. Tests: due reminder sent once; not before its date; stamped so a second hour does not resend.
- U4. **Lane files.** R1. Files: workspace `lanes/job-portals/lane.md`, `lanes/bca-contractors/lane.md`, `lanes/send-test/lane.md`; `scripts/outreach-send/New-SendTestLane.ps1`. Approach: job-portals adds `sales_navigator: yes`, `linkedin_roles`, the LinkedIn message in its pack list, `inmail_allowance: 50`, `subscription_window: 2026-11-10..2026-12-10`, `reminder:`; every lane drops `linkedin_notes_per_month` and `linkedin_notes_day`; the test-lane script writes `outbox/linkedin-note-1.txt`. Tests: `tests/send-test-lane.tests.ps1` updated.
- U5. **sales-navigator skill.** R1a. Files: `.claude/skills/sales-navigator/SKILL.md`, `.claude/skills/sales-navigator/evals/`. Approach: through skill-creator; operations only: find people at a named company, check Open Profile, send one supplied item, read credits left, count its own profile views against the sales-plan limit, stop on a stop signal; a "Learned" section. Tests: eval on structure; grep for lane names and message text finds none.
- U6. **contact-discovery writes LinkedIn lines.** R2. Files: `.claude/skills/contact-discovery/SKILL.md`. Approach: when `lane.md` says `sales_navigator: yes`, use the sales-navigator skill and write one line per person picked under `linkedin_roles` and the sales-plan KD2 rule, with URL, role, seniority, Open, type. Tests: eval on a fixture prospect.
- U7. **collateral-prep drafts LinkedIn items.** R4. Files: `.claude/skills/collateral-prep/SKILL.md`, a new eval under `evals/`. Approach: one item per LinkedIn line, file named per KTD1; pack check fails a missing item or one over its length. Tests: eval with one missing item and one too long.
- U8. **outreach-send and chain-run carry LinkedIn items.** R6a, R8, R10. Files: `.claude/skills/outreach-send/SKILL.md`, `.claude/skills/chain-run/SKILL.md`. Approach: replace the LinkedIn-day text with: send approved LinkedIn items one at a time through the sales-navigator skill via `Invoke-Send`; on a stop signal log `unknown` and WhatsApp the operator; the chain run's review batch lists LinkedIn items. Tests: eval on the chain-run batch fixture.
- U10. **Renewal figures and LinkedIn replies.** R10. Files: `scripts/prospect-engine/Show-ControlLog.ps1` (or the module it calls), `tests/control-log.tests.ps1`, `.claude/skills/prospect-engine/SKILL.md`. Approach: KTD5; when `lane.md` has `inmail_allowance`, the control log adds credits used in `subscription_window`, LinkedIn replies and meetings; the skill records a reported LinkedIn reply. Tests: Pester on the figures; eval on reply recording.
- U9. **Two-lane run.** All R. Files: none committed beyond fixtures under `tests/`. Approach: `New-SendTestLane.ps1` builds a temp workspace with a Sales Navigator lane and a lane without; run the chain to the review batch and the send step with a stub sender. Verification: only the Sales Navigator lane has Sales Navigator lines and LinkedIn messages; the batch lists them; after yes each is logged per recipient.

## Verification Contract

- Each test file: `pwsh -NoProfile -File tests/<name>.tests.ps1`.
- Local gate before push: `pwsh -NoProfile -File <governance-repo>/scripts/Invoke-LocalCI.ps1 -Repo .`.
- No real LinkedIn, WhatsApp or Telegram send during the build; stub callers only.

## Definition of Done

Every traceability row passes and its result is in the PR body; each unit committed alone; no abandoned code left; no prospect data committed.
