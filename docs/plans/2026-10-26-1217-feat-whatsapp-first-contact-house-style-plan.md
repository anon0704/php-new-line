---
title: WhatsApp First-Contact House Style - Plan
type: feat
date: 2026-10-26
topic: whatsapp-first-contact-house-style
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# WhatsApp First-Contact House Style - Plan

## Goal Capsule

- **Objective:** every prospect's cold first-contact WhatsApp, in both lanes, reads the same way: a short greeting, a prospect-specific intro and what we would do for them, then their workflow image with a low-barrier ask, in short separate lines. The owner can read and trust a pack's WhatsApp at a glance, and a yes leads straight to a call.
- **Means:** collateral-prep writes the WhatsApp item to one house style and its pack check enforces it. The outreach sender sends the item as two messages and counts both toward the daily cap (KTD1, KTD2).
- **Product authority:** Letitia (owner), in session on 2026-10-26, after seeing both versions on her own phone. The Product Contract wins on behaviour, the KTDs on mechanism.
- **Stop conditions:** stop and ask the owner if a change would send message 1 twice, let a prospect's two messages land on different days, or need a new column in existing send logs.
- **Execution profile:** PowerShell scripts with plain-assert tests in `tests/`, two skill edits run through skill-creator tests, and owner workspace documents edited outside git.
- **Finish and ship:** commits on this branch. Pushing and opening a PR wait for the owner's go-ahead (repo PRs are on hold).
- **Open blockers:** none.

---

## Product Contract

Product Contract preservation: changed: R16 added — the owner's fallback rule, given while confirming the plan.

### Summary

The cold WhatsApp becomes two messages, sent a few seconds apart. The first is text: the greeting, the lane intro and what we do. The second is the prospect's workflow image, captioned with how it would run for them and "Would you like to know more?" There is no opt-out line and no meeting ask. Each message counts toward the daily cap. Once someone shows interest, Letitia calls them.

### Problem Frame

The eight drafts from the 23 Oct test rounds are inconsistent. They run from about 40 to 75 words, use three different opt-out lines or none, and ask for different things: a 30-minute call, a one-page picture, or an open question. The longer ones pack several claims into one paragraph that the owner did not read. The current template (`working/collateral/04-whatsapp/whatsapp-messages.md` in the workspace) still puts a STOP line in every message, sends the image only after a reply, and asks for a 30-minute look. The sender today sends one message per prospect and counts one toward the cap.

### Key Decisions

- **Two messages: text, then the image with a caption.** The first notification reads as a person's text rather than a photo, and the image arrives in the first contact. (session-settled: user-directed — chosen over one image message with all the lines as its caption, after the owner saw both previews on WhatsApp; only about a quarter of prospects have WhatsApp, so the extra message costs little cap.) Governs R1, R2, R12, R13, R16.
- **No opt-out line, kept legal by counting each message.** (session-settled: user-directed — chosen over keeping a "Reply STOP" line and over two uncounted messages: the Spam Control Act requires an unsubscribe facility only for bulk sends, and counting every message toward the shared cap of 27 a day keeps sends under every bulk threshold.) Governs R10, R12.
- **One message is the first thing to go back to.** (session-settled: user-directed — chosen over cutting other outreach: if the second message ever costs significant outreach, WhatsApp returns to one message before anything else changes.) Governs R16.
- **The ask is fixed and low-barrier.** (session-settled: user-approved — chosen over "Are you interested?" and over alternating the two: one fixed line keeps replies comparable and can be changed in one place.) Governs R9.
- **Lane intros follow the owner's two favourite drafts:** Nam Hong (BCA) and Coreline (job portals). Governs R5, R6.

### Requirements

**Message shape**

- R1. A prospect's cold WhatsApp is two messages, sent in order a few seconds apart. Message 1 is text. Message 2 is the pack's standalone workflow image with a caption.
- R2. Message 1 has three lines: the greeting, the lane intro and what we do. Message 2's caption has two lines: how it would run for them, then the ask. Each line is its own paragraph with a blank line between.
- R3. Each line is one or two short sentences. Several claims are fine, as long as no line becomes a dense paragraph.

**Line content**

- R4. The greeting is always "Hi, this is Letitia from Paul Hype Page, an accounting firm.", with the first name taken from the sender settings.
- R5. In the BCA contractors lane, the intro says what the company does, from its sourced evidence: "I understand [Company] runs [what they do]." For example: "I understand Nam Hong runs turnkey fit-outs with specialist trade sub-contractors."
- R6. In the job-portals lane, the intro names the hiring trigger: "I saw [Company] is hiring for accounts."
- R7. The what-we-do line starts with "We" and states the prospect's angle from its selling case and the lane's rotation row (for example, "We set up AI that reads supplier invoices and matches them to your POs.").
- R8. The how-it-runs line ties the caption to the image, for example: "This is how it would run for [Company]: AI reads and matches, your books are updated, and only the exceptions come to your accounts person."
- R9. The ask is always "Would you like to know more?" No message asks for a call, a meeting, a time slot or a 30-minute anything.
- R10. Neither message carries an opt-out or STOP line. A prospect who asks to stop is never messaged again.

**Sending**

- R11. When a pack has no image because of a named obstacle, message 2 goes as text with the same two lines, and the missing image stays outstanding as the existing rule requires.
- R12. Each WhatsApp message counts as one send toward the shared daily cap of 27, so a WhatsApp prospect uses two places. Both messages of a prospect go in the same slot, and a prospect is queued only when both fit in that day's cap.
- R13. Message 1 is never sent twice. If message 1 went and message 2 failed or its result is unknown, the send is left for the owner to resolve as the sender does today, and any retry sends message 2 only.
- R16. If counting two messages per WhatsApp prospect ever cuts outreach enough to put a lane's meeting target at risk (for example, emails pushed to later days), WhatsApp goes back to one message first: the image with all five lines as its caption. The sender keeps sending a one-message WhatsApp correctly, so the switch needs only a pack change.

**Pack and template**

- R14. The collateral-prep pack check fails a WhatsApp draft that breaks any of R1 to R10.
- R15. The old WhatsApp template and any rule text that conflicts with this house style (STOP lines, the 30-minute ask, image only after a reply) are replaced, not kept alongside it.

### Acceptance Examples

- AE1. **Covers R1, R2, R4, R5, R7, R8, R9.** BCA prospect Nam Hong, rotation row 1 (keying and matching), with an image:

  > **Message 1**
  >
  > Hi, this is Letitia from Paul Hype Page, an accounting firm.
  >
  > I understand Nam Hong runs turnkey fit-outs with specialist trade sub-contractors.
  >
  > We set up AI that reads supplier invoices and matches them to your POs.
  >
  > **Message 2:** [workflow image]
  >
  > This is how it would run for Nam Hong: AI reads and matches, your books are updated, and only the exceptions come to your accounts person.
  >
  > Would you like to know more?

- AE2. **Covers R6.** Job-portals prospect Coreline: the intro line is "I saw Coreline is hiring for accounts." and every other line follows R2.
- AE3. **Covers R11.** The pack's image is outstanding with a named obstacle: message 2 is its two caption lines sent as text, and the pack is not marked complete for media.
- AE4. **Covers R12.** The day has 1 place left in the cap: a WhatsApp prospect is not queued for today and moves to the next day with 2 free places.
- AE5. **Covers R13.** Message 1 is sent and message 2 fails: the prospect is not sent message 1 again, and once the owner resolves it, only message 2 is retried.
- AE6. **Covers R14.** A draft ending "Free 30-min review next week?", carrying "Reply STOP", or putting every line in one message fails the pack check.
- AE7. **Covers R16.** A pack with a single WhatsApp outbox file sends one message, counts one place and logs one send, exactly as before this change.

### Scope Boundaries

- Follow-up messages, reply scripts and what Letitia says on the call are out of scope. This covers the first contact only.
- Other channels (email, call script, LinkedIn note, job-portal PDF) are unchanged.
- Rewriting the 8 archived test-round drafts is out of scope. The house style applies to packs written from now on, starting with the 15 live prospects.
- Watching whether the second message cuts outreach (R16) is the owner's call from the control log. No new metric or alert is built.

### Dependencies / Assumptions

- The no-opt-out decision depends on R12: every message counted, within a cap of 27 a day (about 810 in 30 days and 9,855 a year, all under the Act's thresholds of 100, 1,000 and 10,000). Raising the cap reopens R10.

### Sources / Research

- Spam Control Act s6 bulk thresholds and the Second Schedule unsubscribe requirement: `evidence/collateral-research/legal-platform-rules-study/sources/direct-original-sources-notes.md` (workspace).
- Archived drafts reviewed: `lanes/*/archive/2026-10-23-test-rounds/prospects/*/text-pack.md` (workspace).
- Owner preview on 2026-10-26: both versions sent to the owner's own WhatsApp using the Nam Hong example.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **The two messages are two outbox files: `outbox/whatsapp.txt` (message 1) and `outbox/whatsapp-2.txt` (message 2).** Each keeps today's outbox format, so `Read-Outbox` is unchanged and message 2 can carry its own `Attachment:` line (or none, for R11). A pack with only `whatsapp.txt` is a one-message WhatsApp, which keeps R16's fallback a pack-only change. Rejected: one file with a separator line, which needs a new parser and mixes two hashes into one log row.
- KTD2. **Each message is its own send in the log, matched by key and the outbox file's leaf name for WhatsApp.** Each message writes its own `attempting` and result rows, with its outbox file in the existing `file` column. Matching uses the leaf name (`whatsapp.txt` or `whatsapp-2.txt`), because the log holds the absolute path and the queue a relative one. `Get-SentToday` then counts both messages with no change (R12), and a retry skips a message already `sent` (R13). Rejected: a new `part` column, which would break appends to the existing `sends-whatsapp.csv` files.
- KTD3. **The queue keeps one row per prospect, weighted by its unsent messages.** One row keeps both messages in the same slot (R12). The queue's day counts and its "already went" test read the weight from the outbox files and the log. Rejected: one queue row per message, which could split a prospect across days.
- KTD4. **The cap is checked for all of a prospect's remaining messages before message 1 goes.** With 26 sent today, a two-message prospect moves to tomorrow rather than sending message 1 alone (AE4).
- KTD5. **Both messages go in the same scheduled run, a few seconds apart.** The one-send-per-run spacing in `Invoke-DueSends` treats the prospect as one send. Message 2 goes only after message 1's result is `sent`, and a message 1 that fails or is unknown stops there. The pause is a parameter so tests do not wait.

### High-Level Technical Design

Send flow for one queued WhatsApp prospect (directional):

```mermaid
flowchart TD
    A[Due queue row: prospect, whatsapp] --> B{Unsent messages fit today's cap?}
    B -- no --> T[Move row to tomorrow]
    B -- yes --> C{whatsapp.txt already sent?}
    C -- yes --> E
    C -- no --> D[Send message 1, log attempting then result]
    D --> D2{result}
    D2 -- failed or unknown --> S[Stop: owner resolves; row stays per today's rules]
    D2 -- sent --> E{whatsapp-2.txt exists and unsent?}
    E -- no --> Z[Done]
    E -- yes --> P[Pause a few seconds] --> F[Send message 2, log attempting then result]
    F --> Z
```

### Sequencing

U1 (sender and log) comes first, then U2 (queue), since the queue's weight reads U1's per-file log matching. U3 (outreach-send skill) needs U1's file names. U4 (workspace house style) and U5 (collateral-prep pack check) need no code and can run alongside U1 to U3, U5 after U4.

---

## Implementation Units

### U1. Send both WhatsApp messages and log each one

**Goal:** `Send-OutreachWhatsApp` sends message 1, then message 2 when it exists, with each message checked and logged as its own send.

**Requirements:** R1, R11, R12, R13, R16; KTD1, KTD2, KTD4, KTD5.

**Dependencies:** none.

**Files:**
- `scripts/outreach-send/Send-WhatsApp.psm1`
- `scripts/outreach-send/SendLog.psm1`
- `tests/send-whatsapp.tests.ps1`
- `tests/send-log.tests.ps1`

**Approach:**
1. In `SendLog.psm1`, match WhatsApp log rows on key and file leaf name (KTD2) wherever a send's last row is looked up: `Get-LastSend`, the "already sent" check in `Test-Sendable`, the grouping in `Get-OpenSends`, and `Complete-Send`, which takes the file so it completes the right message. Email and other channels keep key-only matching.
2. Let `Test-Sendable` take how many messages are still to go for the prospect and refuse when today's count plus that number exceeds the cap (KTD4).
3. In `Send-WhatsApp.psm1`, find the prospect's message files (`whatsapp.txt`, then `whatsapp-2.txt` beside it) and skip any already `sent`. Before sending anything, check every remaining file: its `To:` line, its attachment exists, no placeholder, and the recipient is in `contacts.md`. Refuse the whole prospect without sending if any check fails. Then send the files in order through `Invoke-Send`, pause between them, and stop after a message 1 that is not `sent`. The pause is a parameter.
4. Return one overall result for the prospect: `sent` only when every message went, otherwise the first non-`sent` result.

**Patterns to follow:** `Invoke-Send` and `Start-Send` in `SendLog.psm1` (attempting row before the send, under the lock), and the mocked `-Caller` in `tests/send-whatsapp.tests.ps1`.

**Test scenarios:**
- Covers AE1. Two files, the second with `Attachment:`: two caller calls in order, `sendText` with message 1's body, then `sendImage` with message 2's caption. Four log rows (attempting and sent for each file), result `sent`.
- Covers AE3. `whatsapp-2.txt` without `Attachment:`: message 2 goes by `sendText`.
- Covers AE5. Message 1 succeeds and message 2's caller throws: message 2 is logged `failed`. Calling again sends only message 2 (one caller call, to `sendImage`).
- Message 2 times out: logged `unknown`, and a further WhatsApp send in that lane is refused until it is resolved, as today.
- Message 1 fails: message 2 is not attempted (one caller call, no row for `whatsapp-2.txt`).
- `whatsapp-2.txt` names a missing image: the prospect is refused with zero caller calls and no log rows.
- Resolving an unknown message 2 with `Complete-Send` for `whatsapp-2.txt` adds its row to that message, not to message 1.
- Covers AE7. Only `whatsapp.txt` exists: one call, two log rows and result `sent`, exactly as the existing tests expect.
- With 26 attempts already logged today, a two-message prospect is refused before any call. With 25, both messages go.
- Both messages already `sent`: the send is refused as already sent.
- `Get-SentToday` counts 2 for a two-message prospect sent today.
- An email send for the same key is unaffected by WhatsApp's per-file matching.

**Verification:** both test files pass, and the existing WhatsApp and send-log tests pass unchanged.

### U2. Weight queued WhatsApp prospects by their messages

**Goal:** the send queue reserves one place per unsent message, so a WhatsApp prospect lands on a day with room for both messages.

**Requirements:** R12, R16; KTD3, KTD4, KTD5.

**Dependencies:** U1.

**Files:**
- `scripts/outreach-send/SendQueue.psm1`
- `tests/send-queue.tests.ps1`

**Approach:**
1. Give each queue row a weight: 1 for email, and for WhatsApp the number of its message files not yet `sent` in the log.
2. `Add-ToSendQueue` fills a day only while the row's weight fits that day's free places, then moves on to the next day.
3. `Get-PendingFor` sums weights instead of counting rows, and `Test-InLog` treats a WhatsApp row as gone only when every message file is `sent` (matched per KTD2).
4. In `Invoke-DueSends`, move a row to tomorrow when today's count plus its weight would pass the cap, and count the prospect's two messages as the run's one send. A row is dropped after a send attempt whatever the result, as today. A failed message 2 comes back through re-queueing (U3), not by staying in the queue.

**Patterns to follow:** the existing day-filling loop in `Add-ToSendQueue` and the move-to-tomorrow branch in `Invoke-DueSends`.

**Test scenarios:**
- Covers AE4. 26 places used today and one two-message WhatsApp to queue: it is queued for tomorrow, not today.
- 25 used: it is queued today, and the day's pending count rises by 2.
- One-message WhatsApp and email rows still weigh 1.
- Message 1 sent, message 2 failed, prospect queued again: the row weighs 1, and `Invoke-DueSends` sends only message 2.
- `Invoke-DueSends` with a due two-message row sends both messages in one run (two caller calls) and sends no other item that run.
- `Invoke-DueSends` with 26 sent today moves a due two-message row to tomorrow without sending.
- A row whose messages are all `sent` is dropped from the queue.

**Verification:** `tests/send-queue.tests.ps1` passes with the new cases, and the existing cases pass unchanged.

### U3. Write both outbox files in the outreach-send skill

**Goal:** outreach-send copies the pack's message 1 and message 2 into the two outbox files and reports either one missing.

**Requirements:** R1, R11, R16; KTD1.

**Dependencies:** U1.

**Files:**
- `.claude/skills/outreach-send/SKILL.md`

**Approach:**
1. Replace step 2 of "Queue today's sends" for WhatsApp: message 1's text goes to `outbox/whatsapp.txt`, and message 2 goes to `outbox/whatsapp-2.txt` with `Attachment:` naming the pack image (or no attachment when the image is outstanding). Both are copied word for word, as the copy rule already requires.
2. A pack with one WhatsApp message writes only `whatsapp.txt` (R16).
3. For WhatsApp, step 2's "no `sent` or `unknown` row" test applies per message file, so a prospect whose message 2 failed is queued again and only message 2 goes (R13, AE5).
4. In "Resolve an unknown send", name the message file (`whatsapp.txt` or `whatsapp-2.txt`) when completing a WhatsApp send.
5. Run the change through skill-creator tests, per the owner's rule for skill edits.

**Patterns to follow:** the existing outbox wording in step 2 and the copy rule under the skill's rules.

**Test scenarios:**
- A pack with message 1 and message 2 (with an image) produces both files, with the second carrying `Attachment:`.
- A pack whose image is outstanding produces `whatsapp-2.txt` without `Attachment:`.
- A pack with a single WhatsApp message produces only `whatsapp.txt`.
- A prospect whose message 1 is `sent` and message 2 `failed` is queued again. A prospect with both `sent` is not.

**Verification:** the skill-creator evaluation runs these three cases and the outbox files match the pack text exactly.

### U4. Write the house style into the workspace rules

**Goal:** the house style lives once, in the owner's workspace rules, and the old WhatsApp template no longer competes with it.

**Requirements:** R2 to R10, R15.

**Dependencies:** none.

**Files (workspace, outside git):**
- `rules/messaging.md`
- `lanes/bca-contractors/lane.md`
- `lanes/job-portals/lane.md`
- `working/collateral/04-whatsapp/whatsapp-messages.md`

**Approach:**
1. In `rules/messaging.md`, replace the "First cold WhatsApp" row of the first-contact outputs table with the house style: the two messages and their lines (R1 to R3), the fixed greeting (R4), the "We" line (R7), the how-it-runs line (R8), the fixed ask (R9), no opt-out line (R10) and the R16 fallback. Remove, don't add: no new explanatory prose elsewhere.
2. In each `lane.md`, replace the WhatsApp wording with the lane's intro line (R5 or R6).
3. At the top of `whatsapp-messages.md`, replace the "How to use" lead-in with one line saying it is replaced by the house style in `rules/messaging.md`.

**Test expectation:** none — these are owner rule documents with no executable behaviour. They are checked by U5's pack check and the owner's read-through.

**Verification:** the owner reads the changed row and lane lines. A search of `rules/` and both `lane.md` files finds no STOP line or 30-minute ask for WhatsApp.

### U5. Enforce the house style in the collateral-prep pack check

**Goal:** collateral-prep drafts the WhatsApp item as message 1 and message 2 and fails a draft that breaks the house style.

**Requirements:** R1 to R11, R14; AE6.

**Dependencies:** U4.

**Files:**
- `.claude/skills/collateral-prep/SKILL.md`

**Approach:**
1. In step 7 (the pack check), replace item 3's WhatsApp clause with a check against the house style in `rules/messaging.md` and the lane's intro in `lane.md`, citing them rather than copying their wording.
2. State that the pack's WhatsApp item is written as "Message 1" and "Message 2" headings, which is what outreach-send copies (U3).
3. Run the change through skill-creator tests.

**Patterns to follow:** step 7's existing cite-don't-copy wording.

**Test scenarios:**
- Covers AE6. A draft ending "Free 30-min review next week?" fails the check.
- Covers AE6. A draft carrying "Reply STOP" fails the check.
- Covers AE6. A draft with every line in one message fails the check.
- Covers AE1, AE2. A Nam Hong (BCA) draft and a Coreline (job-portals) draft that follow the house style pass.

**Verification:** the skill-creator evaluation runs these cases with the expected pass or fail for each.

---

## Verification Contract

- Script tests: run each changed test file with `pwsh -NoProfile -File tests/<name>.tests.ps1` (`send-whatsapp`, `send-log`, `send-queue`). Each ends with `Complete-Test` and exits non-zero on any failed assertion.
- Skill edits (U3, U5): skill-creator evaluation with the cases listed in each unit.
- Before any push: local CI (`Invoke-LocalCI.ps1` from the governance repo, as the shared rules require), plus `-Suite` for any send suite it leaves out.
- End to end, run by the owner: a two-message WhatsApp from the `send-test` lane to her own number arrives as text, then image with its caption, a few seconds apart, and logs four rows.

## Definition of Done

- U1 to U5 are complete, and each unit's verification holds.
- All script tests pass, including the unchanged existing cases (AE7 behaviour).
- Skill-creator evaluations have run for both skill edits, with the results recorded.
- Local CI is green on the final commit.
- No leftover code from approaches that were tried and dropped.
- The work is committed on this branch. Nothing is pushed until the owner says so.
