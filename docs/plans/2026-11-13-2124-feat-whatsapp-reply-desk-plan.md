---
title: WhatsApp Reply Desk - Plan
type: feat
date: 2026-11-13
topic: whatsapp-reply-desk
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# WhatsApp Reply Desk - Plan

## Goal Capsule

- **Objective:** Every human-typed WhatsApp reply to our outreach reaches the Robins group, where the owner, Eric and Fred read it, within minutes, with a short, sales-forward chase draft that asks for a meeting, and no reply is lost among the auto-replies.
- **Product authority:** The owner (Letitia). Eric and Fred receive the pings and do not approve anything through them.
- **Means:** a scheduled reply desk that polls the gateway, writes its own lane files, and changes prospect status only through `Set-ProspectStatus` (KTD1, KTD2, KTD7).
- **Active scope:** WhatsApp reply capture, recording, classification, the Robins ping and the chase draft. Approval recording, sending replies, learning from replies, and email and LinkedIn reply capture are not active scope.
- **Open blockers:** None for the build. Before the first live run the owner sets the `CHASE_SLOT_HOURS` setting and adds a `chase_lines:` block to each `lane.md`.

## Product Contract

### Summary

A reply desk for the outreach engine. It picks up every WhatsApp reply to a sent message within minutes and records it against the prospect. It classifies each reply by reading its text. Auto-replies and bots are counted and never pinged. Each human reply pings the Robins group with who replied, the reply, its class and a drafted chase that asks for a no-charge 30-minute accounts review.

### Problem Frame

Sending works and is logged. Replies are not captured: a reply is recorded only when the owner tells the engine, and the control log and the hook A/B test count only what she reports. The component meant to handle replies was deferred.

A read-only test on 2026-11-13 found that replies are readable through the existing WhatsApp gateway, and that most of what comes back is not a person. Of 87 prospects messaged since 2026-10-28, 17 replied. Ten of those were auto-replies or bots. Seven were typed by a person: two plain refusals, one "what is this about", one asking how we got the number, one saying they already have this set up, one noting a new accounts hire, and one "Hi". A keyword filter alone mislabelled bots as people, so the reading has to be of the text. The human replies are the only leads the lane has produced, and a fast chase is the only chance to turn a refusal into a meeting.

### Key Decisions

- **Robins is write-only.** The engine posts pings and never reads the group. (session-settled: user-directed — chosen over reading the owner's yes or no from the group: the chat drifts and Eric and the owner can disagree.) Governs R12.
- **Every chase asks for a meeting, with a fresh angle.** The second message does not repeat the opener's "Would you like to know more?"; it leads with an angle other than the one already sent and asks for the review with a concrete time. (session-settled: user-directed — chosen over interest-first and over the same angle: the first hook did not land and the opener already asked.) Governs R14, R15, R16.
- **A privacy question is chased, not dropped.** The draft answers the source first, then asks for the meeting, and does not offer to stop. (session-settled: user-directed — chosen over drop-and-block and over ping-only.) Governs R15.
- **An explicit stop gets one last-touch draft, then the engine queues nothing more to that number.** (session-settled: user-approved — chosen over chasing a stop like any reply: reports and blocks put the sending number, and so every lane, at risk, and the messaging rules say to honour actual opt-outs.) Governs R13.
- **Pings are individual and within minutes**, over an hourly batch or the morning report. (session-settled: user-approved — chosen over batching: a fast chase is the best chance of a meeting.) Governs R10.
- **WhatsApp first.** Email and LinkedIn replies join later; until then the owner keeps reporting those by hand. (session-settled: user-approved — chosen over all three channels at once: it proves capture and classification before adding the least reliable channel.)
- **Ambiguous replies are treated as human.** A false human costs one ping; a false auto loses a lead. Governs R8.
- **Auto-replies are not replies.** They are counted apart and never move a prospect to replied or count in the control log or the hook test. Governs R3.

### How This Work Fits Together

<!-- ce-section: work-relationships -->
This plan covers the WhatsApp reply desk only. The wider breakdown below is the current understanding, not a roadmap.

- Email and LinkedIn reply capture: Depends on this plan proving capture and classification; Shares the classes and the ping.
- Approving and sending chase messages: Still to decide; the owner plans one separate command centre, kept apart from the Robins chat.
- Learning from replies (feeding outcomes back into hooks, collateral and prospect picking): Depends on this plan's reply record.

### Actors

- A1. Letitia, the reply owner. Sees every ping, decides whether and how to send a draft, and sends it herself.
- A2. Eric and Fred, in the Robins group. See the pings and may send drafts themselves.
- A3. The engine. Captures, records, classifies, pings and drafts. Never sends a reply.
- A4. The prospect, replying on WhatsApp.

### Key Flows

- F1. Human reply
  - **Trigger:** A prospect replies on WhatsApp.
  - **Actors:** A4, A3, A1, A2
  - **Steps:** The engine captures and records the reply, classifies it as human, pings Robins with the reply and a chase draft; A1 or A2 sends the draft by hand if they choose.
  - **Covered by:** R1, R2, R3, R6, R10, R14
- F2. Auto-reply or bot
  - **Trigger:** A business's auto-reply, menu bot or away message arrives.
  - **Actors:** A4, A3
  - **Steps:** The engine records it as auto, counts it, and sends no ping.
  - **Covered by:** R2, R3, R7, R11
- F3. Stop request
  - **Trigger:** A prospect says to stop, remove them or not contact them.
  - **Actors:** A4, A3, A1
  - **Steps:** The engine pings with a last-touch draft and queues nothing further to that number.
  - **Covered by:** R13

### Requirements

**Capture and record**

- R1. Every inbound WhatsApp message in a messaged prospect's chat after our first send is captured within minutes of arriving, whichever chat identifier it lands under.
- R2. Each reply is recorded once against its prospect and lane with its text, time and class; reading the same message again creates no second record.
- R3. A prospect moves to replied, and counts in the control log and the hook test, only on a human reply; auto-replies are counted apart.
- R4. The first run records every reply received since 2026-10-28 and pings each earlier human reply once, marked with its age and carrying a chase draft.
- R5. Reply text and the reply record stay in the workspace and never enter git.

**Classify**

- R6. Each reply is classified by reading its text as one of: auto-reply or bot; stop request; source question; context question or bare greeting; refusal or already-covered; interest or a specific question.
- R7. Away messages, "thank you for contacting" greetings that carry no refusal, stop request or question, and menu and command bots (including "chat closed" notices) are auto, even when they read as a person.
- R8. When a reply is ambiguous it is classed human. When a prospect has several replies, its class is its highest.

**Notify**

- R9. The ping names the prospect and lane, the class, the verbatim reply and the chase draft (or the reason none was made), in one message.
- R10. Each human reply pings the Robins group once, within minutes of capture.
- R11. Auto-replies never ping; their count appears in the morning report.
- R12. The engine posts to the Robins group and never reads it.
- R13. A stop request pings with a last-touch draft and, from that reply on, the engine queues no further send to that number.

**Draft the chase**

- R14. A chase draft is very short, leads with an angle the prospect was not yet sent (except R15's answer-first replies), and asks directly for a no-charge 30-minute accounts review, offering two slots on the next two weekdays at hours the owner sets once.
- R15. A source question, a context question or a bare greeting gets a one-line honest answer first (where the number came from, or who we are and what we do), then the meeting ask. A source answer never offers to stop.
- R16. A draft never repeats the opener's "Would you like to know more?".
- R17. Drafts follow the lane's voice rules and draw on the prospect's selling case and the conversation so far, with no claim the owner has not approved.
- R18. The engine sends nothing: a draft exists only in the ping.

### Acceptance Examples

- AE1. **Covers R3, R6, R10.** Given a prospect replies "No thanks", when the desk captures it, then the prospect becomes replied, Robins gets one ping with the reply and a short chase that asks for the review, and the control log counts one reply.
- AE2. **Covers R7, R11.** Given a business replies with "Thank you for contacting us, we will respond shortly", when captured, then it is recorded as auto, nothing is pinged and the prospect is not replied.
- AE3. **Covers R8.** Given a prospect sent an auto-reply and, an hour later, "we already have this set up", then its class is refusal or already-covered and one ping goes out.
- AE4. **Covers R15, R16.** Given a reply "How do you get my mobile no.?", then the draft opens with where the number came from, then asks for the review, and contains no stop offer and no "Would you like to know more?".
- AE5. **Covers R13.** Given a reply "please remove me", then the ping carries a last-touch draft and no later send is queued to that number.
- AE6. **Covers R2.** Given the desk reads the same chat twice, then the reply is recorded and pinged once.

### Success Criteria

- Over one week, no human reply is missed, and none reaches Robins later than about 10 minutes after it arrives. (assumption)
- The owner agrees with the human-versus-auto call on a spot-check of that week's replies. (assumption)

### Scope Boundaries

**Deferred for later**

- Recording the owner's approval and sending replies from the engine (owner plans a separate command centre).
- Learning from replies: feeding results back into hooks, collateral and prospect picking.
- Email and LinkedIn reply capture.
- Voice-note and image replies: none appeared in the test.

**Outside this plan**

- Reading the Robins group in any form.
- Any automatic reply.

### Dependencies / Assumptions

- Replies are readable through the existing WhatsApp gateway (`scripts/outreach-send/Send-WhatsApp.psm1`, `Invoke-WahaGet`); the test read all 87 prospect chats with no failed call, and history reached back to 2026-10-28. All 17 replies seen were in the chat under the phone number; whether a reply can land only under the linked identifier was not shown.
- A single read of a chat returned all messages in the test (limit 100); chats with more traffic than that were not seen.
- The owner edits the workspace `rules/messaging.md`: its "Conversation history, purpose and channel" and first-WhatsApp sections hold that a call follows interest, which R14 replaces for reply drafts.
- Reply drafts and the engine's existing hook A/B counts (`scripts/prospect-engine/Show-ControlLog.ps1`) assume R3 is acceptable to the owner: auto-replies are not counted as replies.

### Outstanding Questions

**Deferred to Planning**

- Which hours the owner sets for the two daily slots in R14 (the `CHASE_SLOT_HOURS` setting; the owner sets it before the first live run).

### Sources / Research

- Capture test, 2026-11-13: read-only, 87 prospects across `bca-contractors` (61) and `job-portals` (26); 157 chats found; 17 replied; 10 auto or bot, 7 human; no failed call. Full results are in the session scratch folder and are not in git.
- `docs/plans/2026-10-27-1835-feat-send-list-plan.md`: reply handling deferred as component 6.
- `scripts/prospect-engine/Register.psm1`: `Set-ProspectStatus` (with the `-Positive` flag) and `Add-HookIncident`; `scripts/outreach-send/MorningReport.psm1`: posts to a group chat; lane setting `notify_to` names the Robins group.
- `docs/plans/2026-11-10-1201-feat-aggressive-hook-ab-test-plan.md`: the hook test counts any reply per company.
- Workspace `rules/messaging.md`: posture, "Conversation history, purpose and channel", "Calls to action and opt-out wording" (honour actual opt-outs).

---

## Planning Contract

Product Contract preservation: restructured, no scope change: two resolved questions written into R4 and R14; clarifying qualifiers added to R7 (a greeting that carries a refusal is not auto), R9 (a ping may carry the reason in place of a draft) and R14 (answer-first replies lead with the answer).

### Key Technical Decisions

- KTD1. **Poll the gateway; no webhook receiver.** A scheduled task runs every 5 minutes around the clock. Each run lists the gateway's chats once and reads only the chats of messaged prospects whose last activity is newer than the previous run's stamp (a workspace file); the first run of each hour sweeps every messaged prospect's chat as a safety net, and a chat the list omits is read, and the first ever run reads all of them. The test read 87 chats in 9 seconds. Re-reading a chat dedupes by message id and pages until a short page, so an outage loses nothing. Governs R1, R2, R4, R10.
- KTD2. **A new engine, `scripts/reply-desk/`, owns three add-only lane files**: `replies.csv`, `reply-pings.csv` and `do-not-contact.csv`. Prospect status changes still go only through `Set-ProspectStatus` in `scripts/prospect-engine/Register.psm1`; the sender reads `do-not-contact.csv` and never writes it. Governs R2, R3, R13.
- KTD3. **Chats are matched to prospects through the send log.** The log's `recipient` digits identify the prospect; each poll reads both the phone-number chat and, when the gateway's linked-id mapping has one, the linked-id chat. The mapping is the gateway's `GET /api/<session>/lids` list of linked-id and phone-number pairs (the endpoint answered in the 2026-11-13 test); with no entry the desk reads the phone chat only. Governs R1.
- KTD4. **The classifier is an ordered rule set in PowerShell, with ambiguity resolving to human.** Order: stop, source question, refusal, bot, context or greeting (a short question asking what this is or who is writing, or a bare greeting), otherwise "interest or a specific question"; the class names are R6's. A prospect with several replies is ranked by this priority: stop, interest, refusal, source, context, auto. Rejected: a model call per reply from a headless task, for its cost and because unattended model runs are unproven here. The spot-check in Success Criteria measures the rules. Governs R6, R7, R8.
- KTD5. **Drafts are class templates filled from lane settings.** Each lane's `lane.md` supplies a `chase_lines:` block (angle name and one pitch sentence). The draft prefers an angle the prospect was sent on no channel and otherwise one other than the angle sent on WhatsApp, found from the lane's rotation table and `rotation-log.csv`; it never repeats the WhatsApp angle, and with no other angle the draft is withheld and the ping says why. The two meeting slots come from the `CHASE_SLOT_HOURS` setting. Lane-specific wording lives only in `lane.md`. Governs R14, R15, R16, R17.
- KTD6. **Pings go to the lane's `notify_to` chat through the existing gateway call**, are not logged as sends and never count toward the daily cap, as the morning report does. A failed post is retried on the next run. Governs R9, R10.
- KTD7. **Status sync is its own step and sets no positive flag.** A human reply is recorded first; a second step moves the prospect from `sent` to replied through `Set-ProspectStatus` with no `-Positive` flag, so a classifier misjudgement never changes the control log's positive count and the owner keeps recording outcomes on her word as today. A busy lane lock leaves the move for the next run, and the move is attempted last so the lock is held briefly. Governs R3.
- KTD8. **Blocking lives in the sender's own check.** `Test-Sendable` in `scripts/outreach-send/SendLog.psm1` returns a reason for a number found in the `do-not-contact.csv` of any lane in the workspace, because one number can be a prospect in two lanes. Governs R13.

### Assumptions

- The gateway keeps messages for every chat the sender has written to (history reached 2026-10-28 in the test).
- A reply that lands only under a linked id is found through the mapping; unverified (Dependencies / Assumptions).
- Pings at any hour are acceptable; the Robins members can mute the group overnight.

### High-Level Technical Design

```mermaid
flowchart TB
  T[Scheduled task every 5 min] --> L[Per lane: prospects with a WhatsApp send in 30 days]
  L --> G[Read phone chat and linked-id chat]
  G --> D{New message id?}
  D -->|no| X[Skip]
  D -->|yes| C[Classify]
  C --> R[Append replies.csv]
  R --> A{Class}
  A -->|auto or bot| N[Count only]
  A -->|human| S[Status sync, then draft and ping Robins]
  A -->|stop| B[Append do-not-contact.csv, status sync, last-touch draft and ping]
```

---

## Implementation Units

### U1. Reply classifier

- **Goal:** Classify a reply text into the R6 classes.
- **Requirements:** R6, R7, R8
- **Dependencies:** none
- **Files:** `scripts/reply-desk/ReplyClass.psm1`, `tests/reply-class.tests.ps1`
- **Approach:**
  - One exported function takes the text and returns the class name.
  - Rules run in the KTD4 order, case-insensitive; a bare greeting of under four words, or a short question asking what this is or who is writing, is context; no match is "interest or a specific question".
  - A reply from a business's own bot or "chat closed" notice is bot even when it opens with "Hi".
- **Patterns to follow:** the plain module and `Assert-*` style of `scripts/outreach-send/TimeoutPings.psm1` and `tests/timeout-pings.tests.ps1`.
- **Test scenarios:**
  - Covers AE2. Away message, "thank you for contacting" greeting, menu text and `/start` each classify as bot.
  - Covers AE3. "thank you. we already have this set in the same way" is refusal; "No thanks" is refusal.
  - A reply that opens "thank you for your message" but says "we are good, we have a new team member" is refusal, not bot.
  - Covers AE4. "Sorry how do you get my mobile no.?" is source.
  - "What is this about?" and "Hi" are context.
  - Covers AE5. "please remove me" and "stop messaging us" are stop.
  - An unmatched sentence and an empty-looking media caption classify as human.
- **Verification:** the unit's tests pass and every observed reply type in Sources has a fixture.

### U2. Chase drafts

- **Goal:** Build the short chase text for each class.
- **Requirements:** R14, R15, R16, R17
- **Dependencies:** U1
- **Files:** `scripts/reply-desk/ReplyDraft.psm1`, `tests/reply-draft.tests.ps1`, `docs/setup.md`
- **Approach:**
  1. Read `chase_lines:` and the rotation table from the lane's `lane.md`; pick the angle per KTD5.
  2. Compute two slots on the next two weekdays from `CHASE_SLOT_HOURS`.
  3. Fill the class template: acknowledge, a one-line source or context answer where the class needs it, the angle line, the review ask with the two slots. The stop class gets the last-touch template with no meeting push beyond one soft line.
  4. Document the setting and the `chase_lines:` key in `docs/setup.md`.
- **Patterns to follow:** `Get-ReplyOwner` and `Get-NoticeChat` for reading a plain `lane.md` line.
- **Test scenarios:**
  - Covers AE1. A refusal draft is short, names a different angle than the one sent, and carries two slots on the next two weekdays.
  - Covers AE4. A source draft opens with where the number came from for each lane and has no stop offer.
  - No draft contains "Would you like to know more".
  - Weekend send-time: slots skip Saturday and Sunday.
  - A lane with no `chase_lines:` returns no draft and a visible reason, so the ping still goes without one.
  - A stop draft has no meeting slots.
- **Verification:** drafts for each class read as one short message in a fixture lane.

### U3. Capture and record

- **Goal:** Read new inbound messages, classify, record and sync status.
- **Requirements:** R1, R2, R3, R4, R5, R7, R8, R13
- **Dependencies:** U1
- **Files:** `scripts/reply-desk/ReplyDesk.psm1`, `tests/reply-desk.tests.ps1`
- **Approach:**
  1. Per lane with a `reply_owner:` line, list prospects from `sends-whatsapp.csv` with a sent message, and choose the chats to read per KTD1.
  2. Read each chat, paging back to the last recorded message id, through `Invoke-WahaGet` in `scripts/outreach-send/Send-WhatsApp.psm1`, by phone chat then linked-id chat from the gateway's lids list (KTD3); keep inbound messages after the first send.
  3. Append unseen message ids to `replies.csv` with time, key, folder, number, text and class.
  4. Run the status sync (KTD7) through `Set-ProspectStatus`, actor `reply-desk`.
  5. Append a stop reply's number to `do-not-contact.csv`.
- **Execution note:** write the mock-gateway test first; the gateway call is injected as a script block, as `Send-MorningReport` does.
- **Patterns to follow:** the add-only CSV helpers in `scripts/prospect-engine/Register.psm1`; `Read-SendLog` for the send log.
- **Test scenarios:**
  - Covers AE6. Reading the same chat twice records one row.
  - Covers AE2. An auto reply appends a row and leaves the status at `sent`.
  - Covers AE1. A human refusal moves `sent` to replied and writes no positive flag.
  - A reply for a prospect already past `sent` is recorded and the status is left alone.
  - A reply that lands only in the linked-id chat is matched to its prospect.
  - A gateway timeout on one chat skips it and the rest are processed.
  - A busy lane lock records the reply and syncs the status on the next run.
  - Covers AE5. A stop reply writes `do-not-contact.csv`.
  - A message older than the prospect's first send is ignored.
  - A busy chat with more than 100 new messages is paged until a recorded id is reached, so none is missed.
  - A chat whose last activity is not newer than the previous run's stamp is not read, except in the hourly sweep.
- **Verification:** a fixture lane with three prospects ends with the expected rows, statuses and no duplicates after two runs.

### U4. Ping and run

- **Goal:** Post one ping per human reply, run the loop and handle the first run.
- **Requirements:** R4, R9, R10, R11, R12, R15, R18
- **Dependencies:** U2, U3
- **Files:** `scripts/reply-desk/ReplyDesk.psm1`, `scripts/reply-desk/Invoke-ReplyDesk.ps1`, `scripts/outreach-send/SendNotice.psm1`, `tests/reply-desk.tests.ps1`
- **Approach:**
  - Export `Get-NoticeChat` from `scripts/outreach-send/SendNotice.psm1` so the desk resolves the Robins chat in the one existing place.
  - For each human or stop reply with no row in `reply-pings.csv`, build the ping (prospect, lane, class, verbatim reply, draft) and post it to `Get-NoticeChat` through `Invoke-Waha`, then append the ping row.
  - A reply older than 24 hours at its first ping is marked as an earlier reply with its age (R4).
  - The entry script takes the workspace from `Get-SendSetting WORKSPACE_DIR` and holds a lock file so two runs never overlap.
  - Nothing reads the group; the module has no read call to the notify chat.
- **Patterns to follow:** `scripts/outreach-send/Send-TimeoutPings.ps1` for the entry script and `Send-MorningReport` for the injected caller.
- **Test scenarios:**
  - Covers AE1. One human reply produces one post containing the reply, its class and a draft.
  - Covers AE2. An auto reply produces no post.
  - Covers AE6. A second run posts nothing.
  - A failed post leaves no ping row and the next run retries it.
  - First run: a 5-day-old human reply posts once, marked with its age.
  - A lane with no `reply_owner:` is skipped.
  - Covers AE5. A stop reply posts the last-touch draft once.
- **Verification:** the mocked end-to-end run over a three-reply fixture posts exactly the expected messages.

### U5. Sender and report integration

- **Goal:** Block sends to a do-not-contact number and count auto-replies in the morning report.
- **Requirements:** R11, R13
- **Dependencies:** U3
- **Files:** `scripts/outreach-send/SendLog.psm1`, `scripts/outreach-send/MorningReport.psm1`, `tests/send-log.tests.ps1`, `tests/morning-report.tests.ps1`
- **Approach:**
  - `Test-Sendable` returns a reason when the recipient's digits are in any lane's `do-not-contact.csv` under the workspace, before the cap checks.
  - The morning report adds one line of yesterday's auto-reply and human-reply counts, read from `replies.csv`, only when it exists.
- **Patterns to follow:** the existing `Test-Sendable` reason strings; the report's optional LinkedIn lines.
- **Test scenarios:**
  - Covers AE5. A number in `do-not-contact.csv` returns a reason and no send goes.
  - A number blocked in lane A is also refused for a send from lane B.
  - A lane without the file is unaffected.
  - The report shows yesterday's counts and omits the line when no replies were recorded.
- **Verification:** existing send-log and morning-report suites still pass with the new cases.

### U6. Scheduling and docs

- **Goal:** Register the task and bring the docs in line.
- **Requirements:** R10, R11
- **Dependencies:** U4
- **Files:** `scripts/outreach-send/Register-SendTasks.ps1`, `docs/architecture.md`, `docs/setup.md`
- **Approach:**
  - Add the 'Outreach reply desk' repeating task (every 5 minutes, all day) to the registration script; registering it on a machine stays the owner's step, as the script's header states for the others.
  - In `docs/architecture.md` replace "human handles replies ([6] later)" with the reply desk, and record that component 6 sets `replied` and the reply files.
  - In `docs/setup.md` document `CHASE_SLOT_HOURS`, `chase_lines:` and the new task.
- **Test expectation:** none -- registration and documentation; verified by a parse check of the script and by the docs reading consistently.
- **Verification:** the script parses and the docs name the same task, setting and lane key.

---

## Verification Contract

- Run each new and changed suite with `pwsh -NoProfile -File tests/<name>.tests.ps1` (`reply-class`, `reply-draft`, `reply-desk`, `send-log`, `morning-report`), and the unchanged `control-log` and `register` suites as regression checks; each must print `All checks passed.`
- Run the local gate before any push: `pwsh -NoProfile -File <governance-repo>/scripts/Invoke-LocalCI.ps1 -Repo <repo-path>`.
- Review: the native code review, plus the repo's two independent reviewers for an engine change (lane-specific content only in `lane.md`; each engine within its own job), on blockers only, then one simplification pass.
- No test or fixture holds a real prospect, number or reply; fixtures use invented companies and the generic reply wordings in Sources.
- No live gateway call runs in any test, and nothing is posted to the Robins group during the build.

## Definition of Done

- U1 to U6 are complete and their tests pass; the full local gate is green.
- AE1 to AE6 each have a test that covers them.
- `docs/architecture.md`, `docs/setup.md` and the plan agree with the code on the task name, the setting and the lane key.
- No dead-end or experimental code remains in the diff.
- The workspace edits the owner makes (the `chase_lines:` block in each `lane.md`, the `CHASE_SLOT_HOURS` setting, and the `rules/messaging.md` change in Dependencies) are named in the pull request, not made by the build.
