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

- **Objective:** each approved first-contact item reaches its intended recipient once, from the right sender, only after a named person approves that exact send, and every send is recorded.
- **Product authority:** the owner. Business and compliance rules stay in the workspace `rules/`; lane settings stay in each `lane.md`.
- **Means:** a thin skill that runs scripts. Email and WhatsApp go through the owner-services `mail` and `whatsapp` commands; this repository holds no credentials.
- **Stop conditions:** this plan authorises no send; every real send needs its own named approval.
- **Open blockers:** Q1 and Q2, both for the owner.

## Product Contract

### Summary

Component 4 takes an approved first-contact pack and the prospect's `contacts.md`, shows the approver exactly what will go, to whom and from which account, and then sends it (email, WhatsApp) or hands it to a person to send (LinkedIn, calls, job portals). Each send is added to a send log, and the prospect moves to `sent` after its first send. Replies stay with a named person.

### Key Decisions

- **First contact only.** Follow-ups and replies are component 6.
- **Software sends only where the platform allows it.** Email and WhatsApp have owner-services commands that preview and send only on a yes. LinkedIn's User Agreement bans automated invitations, and calls and portal forms need a person. Governs R2, R3.
- **Sending approval is separate from pack approval.** A pack approval says the content is right; a send approval names version, recipient, channel and account. Governs R4.
- **The send log prevents duplicates.** No email or WhatsApp provider does this for us. Governs R6, R7.

### Requirements

**Channels**
- R1. Only the first-contact items the lane's `lane.md` lists are sent.
- R2. Email and WhatsApp are sent through the owner-services commands after a preview of the exact message, attachments, recipient and sender account.
- R3. LinkedIn notes, calls and job-portal submissions are sent by a person from a copy-ready item; so is any email or WhatsApp whose command or account is unavailable, from the account named in its approval. The result and the account used are recorded on that person's word.

**Approval and checks**
- R4. Each send needs a named person's approval of that item version (file name plus content hash), recipient, channel and sender account, read back first and added as one row to the lane's `approvals.csv`. No bulk approval.
- R5. A send is refused if the item changed since approval, still holds a bracket placeholder such as `[Name]`, or goes to a route not in `contacts.md`.

**Records**
- R6. Every attempt is added to an add-only send log in the lane: time, prospect, channel, account, recipient, item version, sent by software or by hand, and result (sent, failed or unknown) with any error.
- R7. One first-contact send per prospect per channel: a send is refused when the log shows that channel as sent or unknown. Unknown (for example a timeout) stays until a person checks and records the result.
- R8. The prospect moves to `sent` after its first successful send, through the register's write module.
- R9. Whoever handles replies reports any request not to be contacted at once; the prospect moves to `closed` with that reason, and every send checks the status first.

**Readiness**
- R10. The engine refuses any send for a lane until its `lane.md` names who handles replies, and any software send until it names the sender account for that channel.
- R11. Each run records time, counts and errors, and ends with a feedback handoff.

### Acceptance Examples

- Covers R5. An approved email is edited afterwards: the send is refused until the new version is approved.
- Covers R7. A WhatsApp send times out: it is logged as unknown, and a second WhatsApp to that prospect is refused until a person records what happened.
- Covers R3, R8. The owner sends the LinkedIn note herself and says so: a by-hand row is logged and the prospect moves to `sent`.

### Scope Boundaries

- Out: replies, follow-ups and timed sends; buying lists, tools or accounts; adding accounts to owner-services (a separate owner-services change).
- Spam Control Act duties follow `rules/sales-plan.md` (Outreach compliance); opt-out wording follows `rules/messaging.md`.

### Outstanding Questions

**Resolve Before Planning**
- Q1 (owner). Which accounts send? owner-services already has the PHP mailbox lele@php-cpa.com.sg, which can send, but no spare WhatsApp number. Recommendation: send email from that PHP mailbox and add one spare WhatsApp number (ban risk accepted for spare accounts, decision log 2026-10-15-03), never the owner's personal accounts. Until the WhatsApp number exists, no WhatsApp is sent.
- Q2 (owner). Who handles replies in each lane? Recommendation: the owner, until PHP names someone.

**Deferred to Planning**
- Q3. Send log file name and columns; how a send approval row differs from a pack approval row.

### Sources

- `docs/plans/engine-implementation-plan.md` (component 4 row); `docs/architecture.md` (Status, Approvals, Handoffs).
- Workspace: `rules/messaging.md`, `rules/sales-plan.md`, `evidence/decision-log.md`, both lanes' `lane.md`.
- owner-services `mail/README.md` and `whatsapp/README.md`.
- Research, 24 Oct 2026: LinkedIn User Agreement s 8.2; WhatsApp Business Messaging Policy (opt-in needed, so the official API cannot be used for cold contact); Google Workspace sending limits.
