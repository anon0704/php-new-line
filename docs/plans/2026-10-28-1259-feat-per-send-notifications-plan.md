---
title: Per-send WhatsApp notifications with a lane switch
type: feat
date: 2026-10-28
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# Per-send WhatsApp notifications with a lane switch

## Goal Capsule

- **Objective:** The owner gets one WhatsApp line on her reporting number each time a send-list item is sent or submitted, and each lane's `lane.md` chooses per-send notices, the existing 8:30 morning report, both, or neither.
- **Means:** `Complete-Send` fires the notice after it records a result (KTD2), and the morning report skips lanes by the same switch (KTD4).
- **Primary actor:** the owner (Letitia), watching sends on her phone.
- **Scope boundary:** notification only. No change to what is sent, the cap, approval or the queue order.
- **Authority:** the Product Contract below, then the Key Technical Decisions. Stop and report if a unit needs a change to what is sent or to the cap.

Product Contract preservation: Product Contract unchanged.

## Product Contract

### Requirements

- R1. The lane switch. `lane.md` takes one line, `notify: per-send | daily | both | off`. If the line is missing, the lane uses `daily`, which is today's behaviour.
- R2. Per-send notice. When the lane is `per-send` or `both`, each send-list item sends one notice once its result is recorded. That covers email, WhatsApp, LinkedIn note and portal submission, whether the item went from the scheduler or from the app session.
- R3. Notice text. One line in the form `Sent: <lane> · <prospect> · <channel> <n> to <recipient> · <HH:MM> · <sent today> of <cap> today`.
  - A failed send starts `Failed:` instead.
  - An unknown send starts `Unknown:` instead.
  - A WhatsApp row of several messages gets one notice, not one per message.
- R4. Daily report. When the lane is `daily` or `both`, it appears in the 8:30 morning report. When it is `per-send` or `off`, it is left out. If every lane is left out, no morning report is sent.
- R5. Route. Notices go to the existing reporting number (`OWNER_MOBILE`) through the same WhatsApp gateway as the morning report. Notices are not outreach: they are not logged as sends and do not count toward the daily cap.
- R6. A failed notice. A notice that fails to send never blocks, retries or changes the send it reports. The send log stays the record, and the morning report (where it is on) still covers that send.

### Acceptance Examples

- AE1. A lane is set to `notify: both`. A queued email goes at 13:15. One `Sent:` line arrives about then, and the 8:30 report the next day lists it too.
- AE2. A lane has no `notify:` line. Nothing arrives per send, and the morning report is unchanged.
- AE3. In the app session, a portal answer for a `per-send` lane is submitted. One `Sent: … portal …` line arrives.
- AE4. The gateway is down while an email sends. The email is still logged as sent, and no error reaches the sender.

### Key Decisions

- The default is `daily` when the line is missing: nothing changes until a lane opts in, and one line sets it. (session-settled: user-approved — chosen over a default of `both` and over two separate on/off lines: nothing changes until a lane opts in, one line to set.) Governs R1.
- The notice is one line: easy to scan many a day. (session-settled: user-approved — chosen over the line plus the message text: easy to scan many a day.) Governs R3.
- The reporting number is the existing `OWNER_MOBILE` through the existing WAHA gateway. (session-settled: user-directed — chosen over a new number or setting: the owner said no further configuration is needed.) Governs R5.

### Scope Boundaries

- No new phone number, setting or gateway session.
- No quiet hours and no batching of notices.
- No per-channel switches.

## How This Work Fits Together

- **Where it lives:** the notice belongs to the sending engine (outreach-send), triggered where `Complete-Send` in `scripts/outreach-send/SendLog.psm1` records a result.
- **Morning report:** it already reads every lane through `MorningReport.psm1`. R4 only filters it by the switch.
- **Where the switch is read:** `SendLog.psm1`, beside `Get-ReplyOwner`, from a plain `notify:` line in `lane.md` (KTD1).

## Success Criteria

- Each of AE1–AE4 is covered by a test in `tests/`.
- Two reviewers check it: one that the setting sits only in `lane.md`, and one that sending stays within its own job.
- No `SKILL.md` text changes (KTD2), so skill-creator evals are not triggered. If a review adds skill text, it replaces existing text and gets an eval under `.claude/skills/outreach-send/evals`.

## Planning Contract

### Key Technical Decisions

- KTD1. Read `notify:` with a `Select-String` line match in `SendLog.psm1` (`Get-NotifyMode`), the way `Get-ReplyOwner` and `linkedin_notes_day` are read. Not in `LaneSettings.psm1`: it parses only the prospect-collection block, which belongs to the prospects engine, and it throws when that block is absent, which a sending lane may legitimately lack. An unrecognised or missing value is `daily`, and the read never throws, so a typo cannot stop a send. Governs R1.
- KTD2. The hook is `Complete-Send`, the single place every route's result is recorded: scheduler email and WhatsApp (through `Invoke-Send`), and the app-session LinkedIn and portal submissions, which `SKILL.md` already routes through `Complete-Send`. So no skill text changes. Governs R2.
- KTD3. A new `scripts/outreach-send/SendNotice.psm1` formats and sends the notice through `Invoke-Waha` and `ConvertTo-ChatId` (same route as `Send-MorningReport`). `Complete-Send` imports it lazily inside the call, as `Invoke-DueSends` already does for `MorningReport.psm1`, because `Send-WhatsApp.psm1` imports `SendLog.psm1`. The call sits in a try/catch that discards every error (R6), after the log row and the status move, and writes no send-log row (R5). `SendLog.psm1` exports `Set-NoticeCaller`, which sets a module-level scriptblock that `Complete-Send` passes to the notice, so tests reach every route (`Invoke-Send`, `Invoke-DueSends`) without touching the gateway. Governs R2, R5, R6.
- KTD4. `Get-MorningReport` skips a lane whose mode is `per-send` or `off`. When lanes exist and all are skipped, it returns nothing and `Send-MorningReport` sends nothing. A workspace with no lanes keeps today's output. Governs R4.
- KTD5. Notice contents. `<lane>` is the lane folder name, `<prospect>` the register `name` (the key if absent), `<n>` the pack item number from the logged row's file (`$last.file`, since LinkedIn and portal pass no `-File`): `email-2.txt` and `whatsapp2.txt` are 2, `whatsapp-2.txt` (message 2 of contact 1) is 1, otherwise 1, `<HH:MM>` Singapore time now. The `<sent today> of <cap>` part uses `Get-SentToday` and `Get-DailyCap` and applies to email and WhatsApp only, the capped channels. LinkedIn and portal notices omit it, because they have no daily cap. Governs R3.
- KTD6. One notice per WhatsApp row: a `sent` result for a message notifies only when it is the row's last message (`Get-WhatsAppMessages` on the logged row's file); `failed` and `unknown` always notify, since the row stops there. The `call` channel never notifies (R2 lists four channels). An owner-resolved unknown send (`-Actor owner`) notifies like any other recorded result. Governs R3.

### Assumptions

- Each notice makes one gateway call that can wait up to the existing 60 second timeout when the gateway is down, delaying the next item but not changing it. Accepted.
- A portal item stopped at the review page under `portal_submit: no` is logged `failed` by the skill, so a `per-send` lane gets a `Failed:` notice for it. Accepted rather than matching on message text; owner to confirm.
- A lane set to `per-send` or `off` is left out of the report, but the "sender did not run" warning still goes, so a dead sender is never silent.

## Implementation Units

### U1. Lane switch parsing

- **Goal:** `Get-NotifyMode` returns `per-send`, `daily`, `both` or `off` for a lane directory.
- **Requirements:** R1; KTD1.
- **Dependencies:** none.
- **Files:** `scripts/outreach-send/SendLog.psm1` (add and export `Get-NotifyMode`); `tests/send-log.tests.ps1`.
- **Approach:** follow `Get-ReplyOwner`; match case-insensitively and trim; fall back to `daily`.
- **Test scenarios:**
  - Each of the four values is returned as written (also `Both` and trailing spaces).
  - No `notify:` line, no `lane.md`, and `notify: sometimes` all return `daily`.
  - A `notify:` line elsewhere in the file works, like `reply_owner:`.
- **Verification:** `pwsh -NoProfile -File tests/send-log.tests.ps1`.

### U2. Per-send notice from Complete-Send

- **Goal:** a recorded result sends one notice when the lane is `per-send` or `both`, and never disturbs the send.
- **Requirements:** R2, R3, R5, R6; AE1, AE3, AE4; KTD2, KTD3, KTD5, KTD6.
- **Dependencies:** U1.
- **Files:** `scripts/outreach-send/SendNotice.psm1` (new: format and send); `scripts/outreach-send/SendLog.psm1` (call it from `Complete-Send`, add `-NoticeCaller`); `tests/send-notice.tests.ps1` (new).
- **Approach:** after the log row and status move, if mode is `per-send` or `both` and the channel and message qualify, build the line and send it to `OWNER_MOBILE` as `/api/sendText`. Pass the injected caller when given.
- **Test scenarios:**
  - AE1: `both` lane, email `sent`: one line starting `Sent: <lane> · <name> · email 1 to <address> · HH:MM · <n> of 27 today`, no new send-log row, `Get-SentToday` unchanged.
  - Email-2 file gives `email 2`; `failed` gives `Failed:`; `unknown` gives `Unknown:`.
  - AE3: `per-send` lane, portal `sent` through `Complete-Send` directly: one `portal` line with no `of <cap>` part. Same for LinkedIn.
  - AE2: no `notify:` line and `daily` and `off`: the caller is never invoked.
  - Three-message WhatsApp: `sent` on messages 1 and 2 gives nothing, on message 3 gives one line; a `failed` on message 2 gives one `Failed:` line.
  - `call` channel gives nothing.
  - AE4: a caller that throws (and one with `OWNER_MOBILE` unset): `Complete-Send` returns normally, the `sent` row and the status move are in place.
  - An existing `Invoke-Send` test on a lane without `notify:` still passes untouched.
- **Verification:** `pwsh -NoProfile -File tests/send-notice.tests.ps1` and `tests/send-log.tests.ps1`, `tests/send-whatsapp.tests.ps1`, `tests/send-email.tests.ps1`.
- **Added test scenarios:** `Invoke-Send` on a `per-send` lane with `Set-NoticeCaller` set sends one notice; a `portal` `failed` result gives `Failed:`.

### U3. Morning report filter and setup note

- **Goal:** the 8:30 report covers only `daily` and `both` lanes, and `lane.md` setup documents `notify:`.
- **Requirements:** R4; AE1, AE2; KTD4.
- **Dependencies:** U1.
- **Files:** `scripts/outreach-send/MorningReport.psm1`; `tests/morning-report.tests.ps1`; `docs/setup.md` (add `notify: per-send|daily|both|off` to the per-lane settings list in step 7, default `daily`).
- **Approach:** before the "sender did not run" check, drop lanes whose `Get-NotifyMode` is `per-send` or `off`; return `$null` when lanes exist and all were dropped; then run the stamp check and the loop over the kept lanes only; `Send-MorningReport` returns without calling the gateway on `$null`.
- **Test scenarios:**
  - Existing fixture (no `notify:` lines) gives an identical report, so the current assertions are unchanged.
  - A `per-send` lane's sends, replies and backlog are absent from the counts; a `both` lane's are present.
  - All lanes `per-send` or `off`: `Get-MorningReport` returns nothing and `Send-MorningReport` makes no gateway call and writes no log row, even when the sender did not run.
  - A workspace with no lanes gives today's output.
- **Verification:** `pwsh -NoProfile -File tests/morning-report.tests.ps1`.

## Verification Contract

- Run each changed test script with `pwsh -NoProfile -File tests/<name>.tests.ps1`: `send-log`, `send-notice`, `morning-report`, `send-whatsapp`, `send-email`, plus `send-queue` as a regression check.
- Run the local gate (`Invoke-LocalCI.ps1`) before any push.
- Review: two independent reviewers each round, as `AGENTS.md` requires. One checks that `notify:` sits only in `lane.md` and is not special-cased by lane name. The other checks that the notice stays a report (no log row, no cap effect) and that prospects, contacts and collateral code is untouched.
- Nothing is sent to the real gateway in any test; every test passes a caller.

## Definition of Done

- U1 to U3 complete, with AE1 to AE4 each covered by a named test in `tests/`.
- A lane without `notify:` behaves exactly as before, shown by the unchanged existing tests.
- The local gate and both reviews pass.
- No abandoned experiments or dead code remain in the diff.
