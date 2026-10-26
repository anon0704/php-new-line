---
title: WhatsApp First Contact - Plan
type: feat
date: 2026-10-26
topic: whatsapp-first-contact-house-style
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# WhatsApp First Contact - Plan

## Goal Capsule

- **Objective:** each prospect's cold WhatsApp reads as relatable, easy to read and persuasive, written for that prospect from the owner's principles and preferred example. It goes out exactly as collateral prep wrote it: as many messages as the pack shows, each one counted toward the daily cap.
- **Means:** the sales approach lives in the workspace's `rules/messaging.md` (First cold WhatsApp). How a pack shows its messages lives in the 1 → 4 handoff in `docs/architecture.md`. Sending, counting and retrying live in component 4 (`scripts/outreach-send/` and the outreach-send skill).
- **Product authority:** Letitia (owner), 2026-10-26.
- **Stop conditions:** stop and ask before turning any sales preference into a fixed rule or lane setting, or before writing the same fact in a second place.
- **Finish and ship:** this branch carries the collateral side and the docs. The sending side is handed to the session working on outreach-send.
- **Open blockers:** none.

---

## Product Contract

Product Contract preservation: changed: R1 to R16 replaced, 2026-10-26. The owner rejected a fixed house style and lane intro lines in favour of principles plus a preferred example. Collateral prep now decides the number of messages.

### Summary

The owner's preferred cold WhatsApp (a short text, then the workflow image with a caption, ending "Would you like to know more?") becomes the model in `rules/messaging.md`, not a template. Collateral prep adapts it to each prospect and may use one, two or more messages. Component 4 sends what the pack shows.

### Problem Frame

The eight drafts from the 23 Oct test rounds were inconsistent in length, opt-out wording and ask, and the long ones packed several claims into one unreadable paragraph. The owner picked one clear winner. A first attempt wrote that winner down as fixed rules: always two messages, a lane-specific intro line in `lane.md`, and a pack check that failed any other shape. That removed the flexibility sales needs, and it spread one decision across several documents.

### Key Decisions

- **Principles plus a preferred example, not rules.** Sales adapts to the prospect, and the winner can change when circumstances do. (session-settled: user-directed — chosen over a fixed house style with lane intro lines in `lane.md`: it removed sales flexibility and is not configuration.) Governs R1.
- **Firm directives stay firm:** no opt-out or STOP line, and the ask invites interest, never a call or meeting. (session-settled: user-directed — chosen over a "Reply STOP" line and a 30-minute call ask.) Governs R1.
- **Collateral prep decides how many messages; component 4 sends exactly that.** (session-settled: user-directed — chosen over component 4 fixing a two-message shape.) Governs R2, R3.
- **Each message counts toward the daily cap of 27.** This keeps sends under the Spam Control Act's bulk thresholds (100 a day, 1,000 in 30 days, 10,000 a year), which is why no unsubscribe line is needed. (session-settled: user-directed — chosen over uncounted extra messages, which would need a STOP line.) Governs R4.
- **One home per fact.** (session-settled: user-directed.) Governs R5.

### Requirements

- R1. `rules/messaging.md` (First cold WhatsApp) holds the WhatsApp principles, the firm directives, the owner's preferred example and the fallback (use fewer messages first if more messages ever cut outreach enough to risk a lane's meeting target). No other document restates them.
- R2. A pack's WhatsApp shows each message separately, in send order, with any image it carries, as the 1 → 4 handoff in `docs/architecture.md` states. Collateral-prep's pack check checks the handover against that handoff, not against a fixed number of messages or fixed wording.
- R3. Component 4 sends a WhatsApp as the messages its pack shows, in order and a few seconds apart, never sending a message twice. A failed later message is retried alone.
- R4. Component 4 counts each WhatsApp message as one send toward the shared daily cap, and queues a prospect only on a day with room for all its unsent messages.
- R5. `lane.md` holds no WhatsApp wording; plans and skills cite R1's and R2's homes rather than copying them.

### Scope Boundaries

- Follow-ups, reply scripts and the call itself are out of scope.
- The 8 archived drafts are not rewritten. The 15 live prospects get WhatsApp drafts when collateral prep builds their packs.

### Sources / Research

- Spam Control Act s6 bulk thresholds and the Second Schedule unsubscribe requirement: `evidence/collateral-research/legal-platform-rules-study/sources/direct-original-sources-notes.md` (workspace).
- The archived drafts the owner ranked: `lanes/*/archive/2026-10-23-test-rounds/prospects/*/text-pack.md` (workspace).

---

## Planning Contract

### Key Technical Decisions

- KTD1. **One outbox file per message:** `whatsapp.txt`, then `whatsapp-2.txt`, `whatsapp-3.txt` and so on. Each keeps today's outbox format, so `Read-Outbox` is unchanged and each message can carry its own `Attachment:` line.
- KTD2. **Each message is its own send in the log**, matched by key and the outbox file's leaf name. The log stores absolute paths and the queue stores relative ones. `Get-SentToday` then counts every message unchanged, and a retry skips a message already `sent`. A new log column was rejected because existing CSVs would stop appending.
- KTD3. **One queue row per prospect, weighted by its unsent messages**, so all of a prospect's messages go in one slot. The cap is checked for all remaining messages before the first goes.

### Sequencing

U4 and U5 (collateral side, this branch) can merge first, because they change no sending. **No WhatsApp should be queued until U1 to U3 have merged**: the current outreach-send copies a whole WhatsApp item into one message.

---

## Implementation Units

### U1. Send every message the pack shows (component 4, handed off)

**Requirements:** R3, R4; KTD1, KTD2. **Files:** `scripts/outreach-send/Send-WhatsApp.psm1`, `scripts/outreach-send/SendLog.psm1`, `tests/send-whatsapp.tests.ps1`. Built for two messages in commit `9d31b61` (branch `handoff/whatsapp-two-message-sender`). It still needs generalising from `whatsapp-2.txt` to any number of messages.

### U2. Weight queued WhatsApp prospects by their messages (component 4, handed off)

**Requirements:** R4; KTD3. **Files:** `scripts/outreach-send/SendQueue.psm1`, `tests/send-queue.tests.ps1`. Built in commit `70f8734`. The weight already equals the number of unsent messages.

### U3. Write one outbox file per message (component 4, handed off)

**Requirements:** R2, R3. **Files:** `.claude/skills/outreach-send/SKILL.md`. Not started. Copy each message the pack shows into its own outbox file, re-queue a prospect with an unsent message, and name the message file when resolving an unknown send. Run through skill-creator.

### U4. Sales approach and handoff format in their single homes

**Requirements:** R1, R2, R5. **Files:** `rules/messaging.md` and both `lane.md` files (workspace, outside git), and `docs/architecture.md` (1 → 4 handoff). **Verification:** the WhatsApp approach appears only in `messaging.md`, and the message format only in `architecture.md`.

### U5. Pack check follows the handoff, not a fixed shape

**Requirements:** R2. **Files:** `.claude/skills/collateral-prep/SKILL.md` (pack check step 3) and `.claude/skills/collateral-prep/evals/`. **Test scenarios:**
- A two-message draft in the preferred style passes.
- A readable one-message draft passes.
- A draft with a 30-minute call ask and a STOP line fails.
- A draft whose intro differs from the example but is relevant passes.

---

## Verification Contract

- Skill-creator evaluation of collateral-prep with the cases in U5. Component 4's script tests and skill-creator pass belong to the handed-off work.
- Local CI (`Invoke-LocalCI.ps1` from the governance repo) on the merged branch before push.

## Definition of Done

- U4 and U5 are complete on this branch, and U1 to U3 are handed off with commit references.
- Skill-creator is green for collateral-prep, and local CI is green.
- No fact from R1 or R2 is written in a second place.
