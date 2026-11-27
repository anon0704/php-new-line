---
title: Sends reach the day's cap, the estimate is true, and a watcher fixes what stops it
type: fix
date: 2026-11-27
---

# Sends reach the day's cap

## Product contract

Goal (owner): the estimate says what will really go, the day's cap really goes, and the owner never has to be the one who notices.

- R1. A row that cannot send never blocks another row and is never counted in an estimate. It stays queued and is shown with its reason.
- R2. Sends missed earlier in the day are caught up the same day: later rows are pulled forward and a run sends more than one per channel when the remaining runs are too few. Catching up early compresses less.
- R3. Every estimate (morning report, status file, dashboard) is sends logged today plus rows that can go today, never above the cap.
- R4. An unknown WhatsApp that the gateway's chat history shows as sent is recorded as sent without the owner. Nothing is ever resent on an unknown.
- R5. A scheduled watcher checks several times a day whether the day is on track, starts a debug-and-fix session when it is not, and ships the fix after every review passes, without asking.
- R6. The owner has one page to see what happened and was fixed, and to approve or comment.

Unchanged: the daily cap, the 30-day limit, the 08:00-20:00 window, approvals, hook arms, send-stop, and no retry of an unknown send.

## Cause (from the live queue, 2026-11-27)

A follow-up WhatsApp to a landline failed on every run, kept its place first in file order and took the run's one WhatsApp. The planner kept giving it and other unsendable rows (a follow-up whose first never went) places in the day, and the morning report counted every row dated today.

## Implementation units

- U1. `SendQueue.psm1`: one `Get-RowHold` answers why a queued row cannot go (hook paused, no arm, pack fault, follow-up with no first send, last attempt refused). The planner, `Get-DayTotal` and the sender use it. `-Depth` still counts waiting follow-ups.
- U2. `Invoke-DueSends`: candidates by due time, refused rows last; a refused attempt does not use the channel's send; per channel the run sends `ceil(rows still to go today / runs left)`; when sendable rows for today fall short of the cap and later rows exist, re-plan first.
- U3. `Invoke-DueSends`: resolve open WhatsApp sends the gateway confirms as sent. `Invoke-DueSends.ps1` fast-forwards its own checkout when on `main`, so merged fixes reach the sender.
- U4. `Get-SendForecast` (cap, sent, ready, projected, held by reason) is the one estimate; the morning report and status file use it.
- U5. `Watch-Sends.ps1`: prints the forecast and the problems found (sender not run, open unknown send, projected below cap, pace behind, refused rows, short runway). A Claude desktop scheduled task runs it through the day and debugs when it reports a problem.
- U6. Owner page: a private page holding counts and the watcher's actions only (no prospect data), with approve and comment per action.

## Verification

- Tests in `tests/send-queue.tests.ps1` for each of R1-R4, seen failing before the change.
- Existing test files pass; local CI passes.
- Live: sends logged through 2026-11-27 reach the cap, or the shortfall is explained row by row.

## Definition of done

Merged after two native reviews per round and the cross-model gate, running in the main checkout, watcher run once for real, page showing live numbers.

## Not in scope

Giving hook arms to queued rows that have none; narrowing the placeholder rule; changing the daily cap.
