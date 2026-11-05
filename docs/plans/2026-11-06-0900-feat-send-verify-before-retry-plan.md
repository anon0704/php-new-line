---
title: Check a WhatsApp send before any retry
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
date: 2026-11-06
---

## Goal Capsule

- **Objective:** a WhatsApp send that errors or times out is checked at the gateway before anything is retried, so the engine settles most such cases itself and the owner is pinged only when it cannot tell.
- **Product authority:** the owner settled the rule and its WhatsApp-only scope in chat on 2026-11-05 and 2026-11-06. Evidence-based choices are marked.
- **Open blockers:** none. The WAHA read endpoint exists in WAHA's documentation (`GET /api/{session}/chats/{chatId}/messages`); its parameters and history depth on this machine's engine are checked in U1 before the verifier is relied on.

## Product Contract

### Current state (checked 2026-11-06)

- **A timeout stops the channel.** `Invoke-Send` logs a timeout as `unknown` (`scripts/outreach-send/SendLog.psm1:282-283`). `Get-OpenSends` then lists it and `Test-Sendable` refuses every send on that channel until the owner resolves it (`SendLog.psm1:200`). Today's case: a 60 s timeout on `create-logic` whatsapp-2 (`bca-contractors`) stopped WhatsApp on that lane.
- **A gateway fault is retried without a check.** `Get-RetryAt` (`SendLog.psm1:118`) retries a `failed` WhatsApp (5xx or dropped connection) 30 minutes on, up to 3 times, before 20:00. A 5xx can follow a message the gateway did deliver, so that retry can double-send.
- **The skill forbids retrying unknown** (`.claude/skills/outreach-send/SKILL.md:24`). The #64 plan made this R3.

### Requirements

- **R1 — Check before settling or retrying.** After a WhatsApp send errors or times out, the engine asks the gateway whether that message went out, before it logs a result and before any retry sends again.
- **R2 — Found means sent.** If the gateway shows the message, the send is logged `sent`, nothing stops, and no retry runs.
- **R3 — Clearly missing means failed.** If the gateway answered and the message is not there, the send is logged `failed` even after a timeout, and `Get-RetryAt` decides the retry as today (30 minutes on, 3 retries, before 20:00). A retry runs the same check before it sends again.
- **R4 — Cannot tell never retries.** If the check errors, returns no history, or cannot match the message, the first result stays as today: a timeout is `unknown` and stops the channel; any other error is `failed`. A retry whose own check cannot tell is logged `unknown` and stops the channel instead of sending, so no retry is ever blind.
- **R5 — Retries run out.** After the last retry fails, the item ends as `failed`, as today. The owner is not asked unless the result is `unknown`.
- **R6 — Nothing else changes.** Email, LinkedIn and portals keep today's behaviour. `lane.md` gets no setting.

### Scope boundaries

- No change to how prospects, packs or approvals work, and no change to the cap counts.
- The open Create Logic `unknown` send is not resolved by this work; the owner decides it.
- Email's check (it depends on the mail server keeping its own Sent copy) and portal and LinkedIn checks are not built.

### Success criteria

- A send that timed out after the gateway delivered is logged `sent`, with no channel stop and no ping.
- A send that errored with nothing at the gateway is logged `failed` and retried on `Get-RetryAt`'s schedule (30 minutes on, up to 3 retries, before 20:00), with a check before each retry.
- A gateway that cannot be read leaves a timeout `unknown` and the channel stopped, as today.

## Planning Contract

- **One rule, one verifier hook.** `Invoke-Send` takes an optional `-Verifier` scriptblock (`SendLog.psm1:269`). On an error or timeout it calls the verifier once and reads `sent`, `missing` or nothing. Email passes none and is unchanged.
- **Verifier lives with WhatsApp.** `Send-WhatsApp.psm1` gets a read call beside `Invoke-Waha` (which is POST-only) and a verifier built from the outbox file. Tests inject a caller, as the send tests do.
- **Matching.** The verifier reads the chat's recent messages and counts a message as ours when it is from us, its text (or image caption) equals the outbox body after trimming whitespace, and its time is at or after the attempt's logged time minus 60 seconds. This is the plan's choice from the evidence and is checked live in U1. A readable list that holds a message from us whose text or caption the matcher cannot read is `cannot tell`; only a readable list with no such message is `missing`.
- **`missing` needs proof the history is readable.** A successful reply with an empty list is `cannot tell`, because an engine that keeps no history would otherwise read every message as missing and cause a double send. A new chat whose first send times out therefore stays `unknown`, as today. Conservative by choice.
- **Retry checks first.** `Send-OutreachWhatsApp` runs the verifier before it re-sends a message whose latest row is `failed`: found logs `sent`, missing sends, and no answer logs `unknown` and stops. A crash-left `attempting` row keeps today's owner resolution, since `Test-Sendable` refuses it before any send. The verifier reads the attempt time from the message's latest `attempting` row in the log, and a retry's check uses the earlier attempt's time too. If it finds the message it logs `sent` through `Complete-Send` and does not send.
- **`Get-RetryAt` gains the timeout text.** Its gateway-fault pattern (`SendLog.psm1:121`) also matches `timed? ?out`, the pattern `Invoke-Send` uses, because a `failed` row carrying timeout text can only come from a verified-missing result. The retry time, count and 20:00 cut-off are unchanged, and `Invoke-LaneDue` keeps pinning the row.
- **Skill text stays.** `SKILL.md:24` (never retry an unknown send) still governs the agent. The #64 plan's R3 is superseded by R3 here for the scripts only: an unknown WhatsApp send is retried only after the check proves it missing.

## Implementation Units

- **U1 — Read endpoint and verifier** (`scripts/outreach-send/Send-WhatsApp.psm1`, `tests/send-whatsapp.tests.ps1`)
  - Add a GET helper beside `Invoke-Waha` using the same session, key and timeout settings, and `Test-WahaSentMessage` returning `sent`, `missing` or nothing per the matching rule.
  - Before relying on it, check the endpoint's parameters and whether history is returned on this machine's engine, from the running gateway's own API documentation page, and record what was found in the PR body. Do not read or resolve the Create Logic chat as part of this check.
  - Tests with an injected caller: message present is `sent`; list present but message absent is `missing`; empty list, caller throws and a message of ours with no readable text are each nothing; an older identical message is `missing`; an image caption is matched.
- **U2 — Rule in `Invoke-Send`** (`scripts/outreach-send/SendLog.psm1`, `tests/send-log.tests.ps1`)
  - Add `-Verifier`. A timeout or error with a verifier result of `sent` logs `sent`; `missing` logs `failed` (also after a timeout); nothing keeps today's mapping.
  - Tests: timeout and verifier `sent` gives `sent` and no open send; timeout and `missing` gives `failed` and `Get-RetryAt` returns a time for that timeout text (add this case beside the existing `Get-RetryAt` tests); timeout and no answer stays `unknown` and the channel stops; an email send with no verifier is unchanged; a verifier that throws is treated as no answer.
- **U3 — WhatsApp sender uses it, retry checks first** (`Send-WhatsApp.psm1`, `tests/send-whatsapp.tests.ps1`)
  - `Send-OutreachWhatsApp` passes the verifier to `Invoke-Send` and runs it before re-sending a message whose latest row is `failed`.
  - Tests: a retry whose message is already at the gateway logs `sent` and sends nothing; a retry whose message is missing sends it; a multi-message pack still stops after a message that is not sent.
- **U4 — Skill line** (`.claude/skills/outreach-send/SKILL.md`)
  - Left as it is. Review found the agent has no gateway access, so "never retry an unknown send" still governs the agent; the scripts settle an unknown only through the check.

## Verification Contract

- `pwsh -NoProfile -File tests/send-log.tests.ps1` and `tests/send-whatsapp.tests.ps1`, plus `send-queue`, `send-notice` and `morning-report` tests, then local CI (`Invoke-LocalCI.ps1`).
- No test reaches a real gateway: every test passes a caller.
- Two independent reviewers per `AGENTS.md`: one checks that lane-specific content sits only in `lane.md`, the other that sending stays within its own job.

## Definition of Done

- U1 to U4 are in one PR with green local CI and the endpoint check recorded in its body.
- No new setting appears in `docs/setup.md` or `lane.md`.

## Risks

- **Double send if history is unreliable.** Mitigated by the readable-history rule and by treating anything unclear as `cannot tell`.
- **Matching a changed message.** The gateway may store a caption or text differently from the outbox body, which would read as `missing`. U1 checks this on the live gateway and falls back to `cannot tell` if the shapes differ.

## Settled-decision note

The #64 plan's R3 ("unknown is never retried") is superseded for one case: an unknown send is retried only when the check proves it missing, which turns it into `failed` first.
