---
title: Collateral deployment (component 4) - Plan
type: feat
date: 2026-10-24
topic: collateral-deployment
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Collateral deployment (component 4) - Plan

## Goal Capsule

- **Objective:** each prospect's approved first-contact pack goes out once per channel, from the lane's sender, within the legal and platform limits, and every send is recorded so the owner can audit it.
- **Product authority:** the owner. Business and compliance rules stay in the workspace `rules/`; lane settings stay in each `lane.md`.
- **Means:** a thin skill that runs scripts for email and WhatsApp, and Claude in Chrome for LinkedIn and job portals. Each user sets up their own sender accounts and keys on their own machine, following `docs/setup.md`; this repository holds no credentials and does not use owner-services.
- **Open blockers:** the WhatsApp number (Q1) and the owner's approval of the rule changes in R14.

## Product Contract

### Summary

Component 4 sends each prospect's first-contact items within a legal daily cap, logs every send by channel, and stops a channel when a send's result is unknown. The owner audits the logs instead of approving each send.

### Key Decisions

- **Audit, not approval gates.** The owner reviews after sending and can stop sending at any time. (session-settled: user-directed — chosen over a named approval for each send: per-send approval is too slow; the owner audits instead.) Governs R4, R14.
- **Claude in Chrome sends LinkedIn notes and job-portal submissions.** LinkedIn's User Agreement (s 8.2) bans automated use, so the LinkedIn account can be restricted; the owner chose this knowing that. (session-settled: user-directed — chosen over a person sending each one by hand.) Governs R2.
- **Each user sets up their own senders.** The repository is shared with PHP's IT team, so no owner-only service is used. (session-settled: user-directed — chosen over owner-services.) Governs R12.
- **Opt-out handling waits for reply monitoring** (component 6). (session-settled: user-directed.)

### Requirements

**Channels**
- R1. Only the first-contact items the lane's `lane.md` lists are sent.
- R2. Email and WhatsApp are sent by script; LinkedIn notes and job-portal submissions by Claude in Chrome; calls by a person, recorded on their word. Before answering a job portal's screening questions, the agent shows the owner a table (question, type, every option, proposed answer and its source, or "no basis — owner to decide") and answers only after she confirms or corrects. A lane's `portal_submit: no` (absent = yes) fills up to the final review page and stops there, logged as failed "stopped at review page".
- R3. Email goes from the lane's sender mailbox (lele@php-cpa.com.sg for both current lanes).

**Sending and limits**
- R4. Sends need no per-send approval. The agent stops all sending at once when the owner says stop, and resumes only when she says so.
- R5. Email and WhatsApp messages together stay at or under 27 a day across all lanes sending from that business: the most that keeps every day of the year under the Spam Control Act bulk line (s 6: more than 100 a day, 1,000 in 30 days or 10,000 a year; 27 × 365 = 9,855). Its unsubscribe and `<ADV>` duties (Second Schedule) then never apply.
- R16. The day's email and WhatsApp sends go out at random times spread between 9am and 8pm Singapore time.
- R6. A send is refused if the item still holds a bracket placeholder such as `[Name]`, or the recipient is not in the prospect's `contacts.md`.

**Records**
- R7. Every attempt is added to an add-only send log in the lane, one log per channel: time, prospect, account, recipient, item file and hash, result (sent, failed or unknown) and any error.
- R8. One first-contact send per prospect per channel: a send is refused when that channel's log already shows the prospect as sent or unknown.
- R9. The prospect moves to `sent` after its first successful send, through the register's write module.

**Timeouts**
- R10. A send whose result is unknown (for example a timeout) is never retried, and that channel stops for the lane until the owner records what happened.
- R11. While any send is unknown, the owner gets a Telegram message every hour from 9am to midnight Singapore time, naming the prospect and channel, until it is resolved.

**Setup and readiness**
- R12. `docs/setup.md` covers each sender: the email mailbox, the WhatsApp number, Claude in Chrome signed in to LinkedIn and the job portals, and the Telegram bot for timeout pings. Keys stay outside the repository.
- R13. The engine refuses to send for a lane until its `lane.md` names who handles replies (Letitia for both current lanes) and the setup check passes for that channel.
- R14. Before the first send, the rule "nothing sends without a named human approval" is replaced by the audit basis in `AGENTS.md`, `docs/architecture.md` and `rules/sales-plan.md`, with the owner's approval.
- R15. Each run records its time, counts and errors, and ends with a feedback handoff.

### Acceptance Examples

- Covers R5, R16. Two lanes have 30 emails and WhatsApps ready: 27 go out at random times between 9am and 8pm, and 3 wait for tomorrow.
- Covers R10, R11. A WhatsApp send times out at 3pm: WhatsApp stops for that lane, and the owner gets a Telegram ping at 4pm, 5pm and so on until she records the result.
- Covers R8. A LinkedIn note already shows as sent for a prospect: a second one is refused.

### Scope Boundaries

- Out: replies, opt-outs and follow-ups (component 6); buying lists, tools or accounts.

### Outstanding Questions

**Resolve Before Planning**
- Q1 (owner). The WhatsApp number to send from. Until it is set up, no WhatsApp is sent.

**Deferred to Planning**
- Q2. Send log file names and columns.

### Sources

- Spam Control Act 2007, ss 2, 4A, 5, 6, 11 and Second Schedule, read on sso.agc.gov.sg, 24 Oct 2026. "Electronic address" includes instant messaging accounts, so WhatsApp counts toward the bulk line.
- WhatsApp Terms of Service (bans "bulk messaging, auto-messaging"); WhatsApp publishes no daily limit for its app. Its official business platform starts at 250 people a day but needs prior opt-in, so it cannot be used for cold contact (Meta developer docs, "Messaging limits", updated 21 May 2026).
- LinkedIn User Agreement s 8.2. Google Workspace sending limits (2,000 messages a day), for a Google sender.
- `docs/plans/engine-implementation-plan.md` (component 4 row); `docs/architecture.md`; workspace `rules/` and both lanes' `lane.md`.

## Planning Contract

**Key Technical Decisions**
- KTD1. PowerShell 7 scripts in `scripts/outreach-send/`, with plain test scripts in `tests/*.tests.ps1` using `tests/TestHelpers.ps1`, as the prospect engine does.
- KTD2. The agent writes the exact outgoing text before anything is queued: `prospects/<prospect>/outbox/<channel>.txt` (first line `To: <email or mobile>`, matched exactly against `contacts.md`; email adds `Subject: ...`; then the body), plus at most one attachment path. Scripts send that file as it is and log its hash, so the owner's audit sees exactly what went. Scripts never decide what to say.
- KTD3. One module, `SendLog.psm1`, is the only writer of the send logs: `sends-email.csv`, `sends-whatsapp.csv`, `sends-linkedin.csv`, `sends-portal.csv` and `sends-call.csv` in the lane folder (R7). It writes an `attempting` row before every send, treated like `unknown`, so a crash mid-send never leads to a second send. One check, `Test-Sendable`, takes the prospect and recipient (an outbox `To:`, or a LinkedIn or portal URL) and covers R6 against that prospect's own `contacts.md`, R8 and the reply owner in `lane.md` (R13) for every channel; it and the `attempting` row run under one lock file in `WORKSPACE_DIR`, so two runs can never both send. A logged call counts as a send for R9. It also answers the shared daily count across every lane in `WORKSPACE_DIR` (R5), and whether a channel is stopped by an unknown result (R10). It moves the prospect to `sent` through `Register.psm1` (R9).
- KTD4. Email goes by SMTP with STARTTLS through .NET `System.Net.Mail.SmtpClient`, so nothing is installed. WhatsApp goes through a WAHA gateway each user runs on their own machine (Docker), through its HTTP send endpoints. Both senders take a `-Caller` scriptblock so tests never touch the network, like `DataGovSg.psm1`. A send that throws on a timeout, or gets no reply, is logged `unknown`; a refused send is `failed`.
- KTD5. Random times: when the runner asks for today's sends, `New-SendQueue.ps1` gives each queued email and WhatsApp a random time between 9:00 and 20:00 Singapore time, after any already queued, within the day's remaining cap (R5, R16), and writes `send-queue.csv` in the lane. Items over the cap stay queued for the next day.
- KTD6. Two Windows scheduled tasks per machine, registered by `Register-SendTasks.ps1`, which the user runs once in setup: `Invoke-DueSends.ps1` every 10 minutes from 9:00 to 20:00 sends due queue items, running `Test-Sendable` and the shared day count before each and giving leftovers a new time the next day; `Send-TimeoutPings.ps1` every hour from 9:00 to 24:00 sends a Telegram Bot API message for each `unknown` row (R11). A `send-stop` file in `WORKSPACE_DIR` makes `Invoke-DueSends.ps1` send nothing (R4).
- KTD7. Settings and keys live in the user's `~/.claude/settings.json` `env` block (`SENDER_SMTP_HOST`, `SENDER_SMTP_PORT`, `SENDER_SMTP_USER`, `SENDER_SMTP_PASSWORD`, `WAHA_URL`, `WAHA_API_KEY`, `WAHA_SESSION`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`). Scheduled tasks do not load that file, so the scripts read its `env` block themselves when a variable is missing.
- KTD8. Prospects at `pack-ready`, `approved` or `sent` can be queued (no approval gate, per R4); the channel log is the only duplicate check (R8).
- KTD9. One skill, `.claude/skills/outreach-send/SKILL.md`, built and tested with skill-creator (evals in `evals/`). Jobs: queue today's sends; send LinkedIn notes and job-portal items with Claude in Chrome, then log them; log a call; resolve an unknown; stop and resume; show today's sends. Claude in Chrome stops and hands over to the person at any CAPTCHA or sign-in.

**Sequencing:** U1, then U2 to U5 in any order, then U6 (setup), U7 (skill), U8 (docs and rules).

## Implementation Units

- U1. **Send log.** Requirements: R5, R7-R10. Files: `scripts/outreach-send/SendLog.psm1`, `tests/send-log.tests.ps1`. Test scenarios: a row per attempt in the right channel log; a second send for the same prospect and channel refused, also after `unknown`; the count adds email and WhatsApp across two lanes for today; a channel with an `unknown` row is stopped for that lane; resolving an unknown adds a row and frees the channel; an `attempting` row blocks a resend; `Test-Sendable` refuses a placeholder, a recipient not in `contacts.md` and a duplicate; the first `sent` moves the prospect to `sent`, later ones do not. Verification: suite passes.
- U2. **Email sender.** Requirements: R2, R3, R6. Files: `scripts/outreach-send/Send-Email.psm1`, `tests/send-email.tests.ps1`. Approach: refuse an outbox file with a `[...]` placeholder or a recipient not found in `contacts.md`; read subject and body; send with the caller; log through U1. Test scenarios: sent, refused, failed and timeout-to-unknown, all with a mocked caller. Verification: suite passes.
- U3. **WhatsApp sender.** Requirements: R2, R6. Files: `scripts/outreach-send/Send-WhatsApp.psm1`, `tests/send-whatsapp.tests.ps1`. Approach: same checks as U2; turn the mobile into a chat id; send text only, because file and image sending needs the paid WAHA Plus; an outbox file naming an attachment is refused. Test scenarios: as U2. Verification: suite passes.
- U4. **Queue and due sends.** Requirements: R4, R5, R16. Files: `scripts/outreach-send/New-SendQueue.ps1`, `scripts/outreach-send/Invoke-DueSends.ps1`, `tests/send-queue.tests.ps1`. Test scenarios: times fall between 9:00 and 20:00 in random order; 30 items with a cap of 27 queue 27 for today; a due item is sent once; a due item over the day's 27 moves to the next day; the stop file sends nothing; a stopped channel is skipped. Verification: suite passes.
- U5. **Timeout pings.** Requirements: R11. Files: `scripts/outreach-send/Send-TimeoutPings.ps1`, `tests/timeout-pings.tests.ps1`. Test scenarios: one message naming each unknown prospect and channel; none when nothing is unknown; none outside 9:00-24:00. Verification: suite passes.
- U6. **Setup.** Requirements: R12, R13. Files: `docs/setup.md`, `scripts/outreach-send/Test-SendSetup.ps1`, `scripts/outreach-send/Register-SendTasks.ps1`. Approach: setup steps for the mailbox, WAHA, Claude in Chrome sign-ins and the Telegram bot; the check confirms each setting, an SMTP login, the WAHA session and the Telegram bot without sending to any prospect, and reports per channel. Verification: the check runs on this machine and names any missing setting.
- U7. **Skill.** Requirements: R1, R2, R4, R13, R15. Files: `.claude/skills/outreach-send/SKILL.md`, `references/telemetry.md`, `evals/`. Approach: built with skill-creator; every Claude in Chrome send runs `Test-Sendable` first and is logged through U1. Description: "Send a lane's first-contact packs and keep the send logs (component 4): queue today's emails and WhatsApps within the legal daily cap, send LinkedIn notes and job-portal items with Claude in Chrome, log calls, resolve a send whose result is unknown, stop or resume sending, and show today's sends. Use whenever the user asks to send, queue, stop or check outreach for a lane, even if they only name the lane. Do not use for picking prospects (prospect-engine), writing packs (collateral-prep) or finding contacts (contact-discovery)." Evals for queue today's sends, a LinkedIn send logged, an unknown resolved, stop then resume, a lane without a reply owner refused. Verification: skill-creator evals pass.
- U8. **Docs and rules.** Requirements: R14. Files: `AGENTS.md`, `docs/architecture.md` (Status and Approvals), `docs/plans/engine-implementation-plan.md` (component 4 row), `.claude/skills/prospect-engine/SKILL.md` (it no longer records `sent` or says it never sends; skill-creator evals rerun); workspace, with the owner's approval: `rules/sales-plan.md` (named approval for sending) and both lanes' `lane.md` (reply owner). Verification: each changed sentence traces to R14 or R13.

## Verification Contract

- Each unit's suite: `pwsh -NoProfile -File tests/<name>.tests.ps1`. Tests use invented fixtures and mocked callers only; nothing reaches a real prospect.
- Before push: local CI (`Invoke-LocalCI.ps1` in the governance repo).

## Definition of Done

- Every suite passes, skill-creator evals pass and local CI is green.
- One lane runs end to end on fixtures: queue, due sends with mocked senders, an unknown that pings, a resolve.
- No real send happens in this build; the first real send waits for the owner after U8's rule changes are approved.
