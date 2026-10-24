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

Component 4 sends each prospect's first-contact items: email and WhatsApp by script, LinkedIn notes and job-portal submissions by Claude in Chrome, and calls by a person. It works on an audit basis: sends go out without a per-send approval, the owner checks the send logs and tells the agent to stop when she finds a problem. Daily caps keep every lane together below the Spam Control Act bulk limits. A send that times out stops that channel and pings the owner on Telegram every hour until resolved.

### Key Decisions

- **Audit, not approval gates.** The owner reviews after sending and can stop sending at any time. (session-settled: user-directed — chosen over a named approval for each send: per-send approval is too slow; the owner audits instead.) Governs R4, R14.
- **Claude in Chrome sends LinkedIn notes and job-portal submissions.** LinkedIn's User Agreement (s 8.2) bans automated use, so the LinkedIn account can be restricted; the owner chose this knowing that. (session-settled: user-directed — chosen over a person sending each one by hand.) Governs R2.
- **Caps come from the law, worked backwards.** Governs R5.
- **Each user sets up their own senders.** The repository is shared with PHP's IT team, so no owner-only service is used. (session-settled: user-directed — chosen over owner-services.) Governs R12.
- **Opt-out handling waits for reply monitoring** (component 6). (session-settled: user-directed.)

### Requirements

**Channels**
- R1. Only the first-contact items the lane's `lane.md` lists are sent.
- R2. Email and WhatsApp are sent by script; LinkedIn notes and job-portal submissions by Claude in Chrome; calls by a person, recorded on their word.
- R3. Email goes from the lane's sender mailbox (lele@php-cpa.com.sg for both current lanes).

**Sending and limits**
- R4. Sends need no per-send approval. The agent stops all sending at once when the owner says stop, and resumes only when she says so.
- R5. Email and WhatsApp messages together stay at or under 27 a day and 900 in any 30 days, across all lanes sending from that business. This stays under the Spam Control Act bulk line (s 6: more than 100 a day, 1,000 in 30 days or 10,000 a year): 900 is 10% under the 30-day line, and 27 a day makes 9,855 a year, so its unsubscribe and `<ADV>` duties (Second Schedule) never apply.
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

- Covers R5. Two lanes have sent 26 emails and WhatsApps today: the next one goes, and the one after waits for tomorrow.
- Covers R10, R11. A WhatsApp send times out at 3pm: WhatsApp stops for that lane, and the owner gets a Telegram ping at 4pm, 5pm and so on until she records the result.
- Covers R8. A LinkedIn note already shows as sent for a prospect: a second one is refused.

### Scope Boundaries

- Out: replies, opt-outs, follow-ups and timed sends (component 6); buying lists, tools or accounts.

### Outstanding Questions

**Resolve Before Planning**
- Q1 (owner). The WhatsApp number to send from. Until it is set up, no WhatsApp is sent.

**Deferred to Planning**
- Q2. The PHP mailbox's own sending limit. Its provider is not Google (its mail goes through onsecureax.com), so setup checks that provider's limit; R5's cap is far below any common provider limit.
- Q3. Send log file names and columns.

### Sources

- Spam Control Act 2007, ss 2, 4A, 5, 6, 11 and Second Schedule, read on sso.agc.gov.sg, 24 Oct 2026. "Electronic address" includes instant messaging accounts, so WhatsApp counts toward the bulk line.
- WhatsApp Terms of Service (bans "bulk messaging, auto-messaging"); WhatsApp publishes no daily limit for its app. Its official business platform starts at 250 people a day but needs prior opt-in, so it cannot be used for cold contact (Meta developer docs, "Messaging limits", updated 21 May 2026).
- LinkedIn User Agreement s 8.2. Google Workspace sending limits (2,000 messages a day), for a Google sender.
- `docs/plans/engine-implementation-plan.md` (component 4 row); `docs/architecture.md`; workspace `rules/` and both lanes' `lane.md`.
