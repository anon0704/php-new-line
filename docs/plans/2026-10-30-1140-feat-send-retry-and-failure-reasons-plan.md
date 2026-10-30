---
title: Send retries, failure reasons and today's forecast
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
date: 2026-10-30
---

## Goal Capsule

- **Objective:** a temporary WhatsApp gateway fault no longer costs a prospect their first contact. The owner can see why any failed send failed, and the morning report tells her how many items go today.
- **Product authority:** the owner settled two choices in chat on 2026-10-30: up to 3 retries, and a report line about today only. The other choices were made from repo evidence and are marked as such.
- **Open blockers:** none. Doc review on 2026-10-30 removed per-retry notices, yesterday's failure lines and the unused-places reason, and limited retries to WhatsApp.

## Product Contract

### Current state (checked 2026-10-30)

- **No retry.** When a send returns failed, `Invoke-LaneDue` takes the row off `send-queue.csv` (`scripts/outreach-send/SendQueue.psm1:448`). The row is gone, so the item is never tried again. A row that throws before sending, such as a not-approved one, stays on the list with the reason in `note`.
- **The reason is already saved.** `Invoke-Send` passes the exception text to `Complete-Send -Message`, which writes it to the send log's `error` column. The per-send notice leaves it out (`scripts/outreach-send/SendNotice.psm1:42`).
- **The report counts every future day.** "Waiting to send" counts every queued row with any due date (`scripts/outreach-send/MorningReport.psm1:60`). Most of these rows are Email 2 follow-ups, which cannot go before their date. When the day doesn't reach 27, it's because there are too few approved first contacts, but the report never says so.

### Requirements

- **R1 — Retry WhatsApp gateway faults.** A WhatsApp send that fails because the gateway connection dropped, or the gateway returned a 5xx error other than R2's case, stays on the send list. It is tried again about 30 minutes later the same day, inside 9:00–20:00, up to 3 retries (4 attempts in all). After the 3rd retry, or once 20:00 is reached, it ends as failed and leaves the list. It is not moved to tomorrow. A retry keeps its time when the planner re-plans the list, as a pinned row does. The retry decision is made once, when the failure is recorded, and the notice and the list both follow it.
- **R2 — Never retry the rest.** A number not on WhatsApp (`no LID found` / `numberExists:false`) and every email failure fail at once, as today. Email is not retried: a dropped mail connection can come after the server accepted the email, so a retry could send the prospect a duplicate. A not-approved or not-sendable row keeps today's behaviour: it stays on the list with the reason in `note`.
- **R3 — Unknown is never retried.** A timeout stays `unknown` and waits for the owner, as today.
- **R4 — A retry takes no extra cap place.** The daily count, the follow-up count and the pre-send weight count each item (key plus message file) attempted today once. A WhatsApp retry sends only its unsent messages.
- **R5 — The reason goes in the notice.** A Failed or Unknown line ends with ` · <reason>`, at most about 60 characters: "not on WhatsApp", "gateway connection dropped" or "timed out, may have gone", and otherwise the error text, trimmed.
- **R6 — One notice per outcome.** A failure that will be retried sends no notice. A retry that works sends the usual Sent line, and the final failure sends the Failed line with its reason.
- **R7 — Today's forecast replaces "Waiting to send".** The morning report line becomes `Going today: <n> of 27`, where n is the email and WhatsApp places planned for today (a WhatsApp counts its messages, as the cap does). Nothing about later days. *(Owner choice.)*

### Scope boundaries

- No change to how prospects or packs are picked, or to approval rules.
- The ID21 number is not changed by this work.
- `lane.md` gets no new setting: the retry policy is the same for every lane. Any lane-specific retry setting would belong in `lane.md`, and none is wanted.

### Success criteria

- A gateway connection drop at 15:11, like Cy Construction's on 28 Oct, sends successfully on its own by about 15:45, with no owner action.
- A number not on WhatsApp, like ID21's, gives one line ending `· not on WhatsApp`, with no retry.
- The morning report reads `Going today: <n> of 27` with the real n.

## Planning Contract

- **No new queue column.** A retry is a queue row kept with `note = pinned` and `due` set 30 minutes on. The retry count is read from the send log: today's `failed` rows for that key and message file.
- **One retry decision.** `Get-RetryAt` (SendLog.psm1) takes the lane, channel, key, file and error text, and returns the next attempt time or nothing. It returns a time only for a WhatsApp, a temporary fault (`Connection dropped`, a connection refused or reset, a 5xx status) whose text does not say `no LID` or `numberExists`, fewer than 3 failed rows today, and a time before 20:00. Complete-Send skips the notice when it returns a time. Invoke-LaneDue keeps the row pinned at that time.
- **Cap by distinct item.** Get-SentToday and Get-SentFollowUpsToday count distinct key-plus-file `attempting` rows today. Test-Sendable's `-Count` check and Get-RowWeight leave out messages already attempted today.

## Implementation Units

- **U1 — Retry decision and cap count** (SendLog.psm1, tests/send-log.tests.ps1)
  - Add `Get-RetryAt`.
  - Change both day counts to count distinct items, and drop already-attempted messages from the `-Count` check.
  - Complete-Send skips the notice when a retry is due.
  - Tests:
    - temporary vs `no LID`;
    - the 4th failure gives no retry;
    - the 19:45 failure gives no retry;
    - email never retries;
    - a retried message keeps the day's count unchanged.
- **U2 — Queue keeps the retry** (SendQueue.psm1 Invoke-LaneDue write-back, Get-RowWeight; tests/send-queue.tests.ps1)
  - A failed WhatsApp with a retry time stays queued, pinned, at that time.
  - Without one, it is dropped as today.
  - Test: a dropped connection is retried on the next due run, and a success ends with the row gone.
- **U3 — Reason in the notice** (SendNotice.psm1, tests/send-notice.tests.ps1)
  - Failed and Unknown lines end ` · <reason>`, using the R5 wording from `$Last.error` or the new row's message.
  - Complete-Send passes `-Message`.
- **U4 — Today's forecast** (MorningReport.psm1, tests/morning-report.tests.ps1)
  - Replace the backlog line with `Going today: <n> of <cap>`.
  - n is the sum of Get-RowWeight over email and WhatsApp rows due today, across reported lanes.

## Verification Contract

- `pwsh -NoProfile -File tests/<name>.tests.ps1` for send-log, send-queue, send-notice and morning-report, then local CI.
- No test reaches a real gateway: every test passes a caller.

## Definition of Done

- U1 to U4 are merged into one PR with green local CI.
- `docs/setup.md` has no new setting.
