---
title: WhatsApp Warm-up Limit - Plan
type: feat
date: 2026-12-04
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# WhatsApp Warm-up Limit - Plan

## Goal Capsule

- **Objective:** a newly linked WhatsApp sending number is not flooded with cold messages, while emails keep going at the normal daily cap.
- **Means:** a per-day WhatsApp message limit read from the workspace sales plan (KTD1).
- **Stop conditions:** any change to the legal cap, to email sending, or to approval rules.
- **Finishes:** a pull request; the owner authorises the merge.

## Product Contract

### Summary

The sender reads a WhatsApp warm-up ramp and sends no more WhatsApp messages in a day than the ramp allows.

### Problem Frame

WhatsApp logged out the old sending line after days of up to 38 cold first-contact messages. A new line is being linked. Queue dates alone cannot hold the volume down, because new rows, catch-up sends and manual moves bypass them.

### Requirements

- R1. `rules/sales-plan.md` may set `whatsapp_ramp_start: yyyy-MM-dd` and `whatsapp_ramp: n,n,...`: messages allowed per day counted from the start day; the last value holds afterwards.
- R2. With neither key, behaviour is unchanged. With either key present and the pair unreadable, or before the start day, no WhatsApp goes.
- R3. The limit counts WhatsApp messages across every lane, using the same test as the daily cap for whether an attempt holds a place.
- R4. A row over today's limit waits in the queue: not refused, no ping, and today's places go to emails instead.
- R5. A direct send over the limit is refused with the reason.
- R6. While a ramp is set, queued WhatsApps do not count toward the refill loop's queue depth.

## Planning Contract

### Key Technical Decisions

- KTD1. One function in `SendLog.psm1` returns today's (or a given day's) limit, or nothing when no ramp is set; the planner, sender, forecast and `Test-Sendable` all use it. (session-settled: user-directed — chosen over queue due dates alone: dates are bypassed by new rows and catch-up.)
- KTD2. The planner gives each day at most its WhatsApp limit, so email fills the rest of the cap. The sender skips, without refusing, a WhatsApp that would pass today's limit.
- KTD3. No new hold reason: the forecast counts an over-limit row as later, so alerts and pings need no change.

## Implementation Units

### U1. Limit and enforcement

- **Goal:** R1-R6.
- **Files:** `scripts/outreach-send/SendLog.psm1`, `scripts/outreach-send/SendQueue.psm1`, `tests/send-log.tests.ps1`, `tests/send-queue.tests.ps1`, `docs/setup.md` (one line).
- **Patterns to follow:** `Get-LinkedInSettings` and the LinkedIn ramp; `Get-SentToday` and `Test-HoldsPlace`.
- **Test scenarios:**
  - No keys: no limit; ramp days index from the start day; last value holds.
  - Unreadable or half-set pair, and a day before the start: limit 0.
  - `Test-Sendable` refuses a WhatsApp past the limit, allows email, and does not count a send the gateway refused for a logged-out session.
  - The planner puts no more than the limit on a day and fills the rest with emails.
  - A due run leaves the over-limit row queued with no note, and still sends the email.
  - Forecast: over-limit rows are not ready; depth leaves queued WhatsApps out while a ramp is set.

## Verification Contract

- `pwsh -NoProfile -File tests/send-log.tests.ps1` and `tests/send-queue.tests.ps1` pass.
- `Invoke-LocalCI.ps1 -Repo . -Scope Full` is green on the final commit.

## Definition of Done

R1-R6 hold with tests, local CI is recorded green, reviews have no open blocker or high or medium finding, and no abandoned code is left in the diff.

## Scope Boundaries

Considered and not built: randomised minute-level spacing (the sender already spreads one by one over the day; revisit if WhatsApp flags the new line); an automatic ramp reset on logout (a logged-out gateway already holds every WhatsApp).
