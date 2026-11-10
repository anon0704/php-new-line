---
title: Morning report in Robins group, new format - Plan
type: feat
date: 2026-11-10
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Morning report in Robins group, new format - Plan

## Goal Capsule

- **Objective:** Each morning the Robins group reads one short WhatsApp message with today's scheduled count and yesterday's reached companies and send totals, formatted with working WhatsApp bold and bullets.
- **Means:** a script-built message sent to a `REPORT_TO` chat, reusing the group-or-mobile logic per-send notices already use (KTD1, KTD2).
- **Authority:** Product Contract requirements, then KTDs; a unit overrides neither.
- **Stop conditions:** stop and report if the gateway cannot send to the group id, or if a printed value cannot be traced to a script source.
- **Execution profile:** code, PowerShell, tests in `tests/`.
- **Ships:** one branch, one pull request; the owner adds the `REPORT_TO` line to her own `~/.claude/settings.json`.

---

## Product Contract

### Summary

The 8:30 morning report moves from the owner's own mobile to the Robins WhatsApp group and takes the owner's new format. A script builds it from the send logs and queue; no model is involved.

### Problem Frame

The report goes to one phone and carries lines the owner no longer wants (follow-ups, portal applications, responses). Her group reads a different, shorter layout, with bold headings and bullets that WhatsApp must render.

### Requirements

**Format**
- R1. The message reads, with a blank line after the first heading and after the total line: `*Scheduled today, <d MMM yyyy> (<day>): <n> of <cap>*`, `*Outreach report for <d MMM yyyy> (<day>)*`, `Companies reached: <N>`, `Total Emails + WhatsApp sent = <N>`, `* Emails sent: <N>`, `* WhatsApps sent: <N>`.
- R2. Bold is `*text*` with no space inside the asterisks, and bullets start `* `, so WhatsApp renders both.
- R3. Day names are Mon, Tues, Wed, Thurs, Fri, Sat, Sun.
- R4. The follow-ups, portal applications and responses lines are dropped.
- R5. Every printed value comes from a named script source (table in the Planning Contract).

**Target**
- R6. The report goes to the chat named by the `REPORT_TO` setting (a group id or a Singapore mobile), or to `OWNER_MOBILE` when `REPORT_TO` is unset.
- R7. The "sender did not run" message also goes to that chat, under the bold report heading `*Outreach report for <d MMM yyyy> (<day>)*`.
- R8. Per-send notices stay exactly as they are.

### Key Decisions

- **Format and dropped lines come from the owner's sample.** (session-settled: user-directed — chosen over keeping the current plain lines: the owner supplied the new layout.) Governs R1, R4.
- **Day names follow her spelling "Tues" and "Thurs".** (session-settled: user-directed — chosen over the .NET short names Tue and Thu: she wrote "Tues".) Governs R3.
- **Target is a `REPORT_TO` setting with an `OWNER_MOBILE` fallback.** (session-settled: user-approved — chosen over hard-coding the group id in the repo: keeps the id out of the repo.) Governs R6.
- **Per-send notices are untouched.** (session-settled: user-directed — chosen over also moving them: they already post to the group through `notify_to`.) Governs R8.

### Scope Boundaries

- Not changing the per-send notice text, the send cap, or the 8:30 task registration.
- Not editing the owner's real `~/.claude/settings.json`; the final report gives her the one `REPORT_TO=<Robins group id>` line to add, with the id itself.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **One shared chat-target helper.** `ConvertTo-ChatTarget` in `scripts/outreach-send/Send-WhatsApp.psm1` returns a group id (`^[\d-]+@g\.us$`) unchanged and otherwise calls `ConvertTo-ChatId`. `Get-NoticeChat` and the morning report both use it, so the logic lives once. `ConvertTo-ChatId` stays mobile-only so the prospect sender still refuses a group as a recipient. (session-settled: user-directed — chosen over duplicating the regex in the report module: the owner asked to reuse the notice logic.)
- KTD2. **Chat resolved inline in `Send-MorningReport`.** It reads `REPORT_TO` through `Get-SendSetting`, falls back to `OWNER_MOBILE` when `REPORT_TO` throws as unset, and passes the result to `ConvertTo-ChatTarget`. It takes an optional `-SettingsPath`, handed straight to `Get-SendSetting`, so tests can isolate the fallback from the real settings file. No new function or export. Governs R6.
- KTD3. **Day label helper.** `Get-DayLabel([datetime])` returns `d MMM yyyy (<day>)` using `ToString('d MMM yyyy', InvariantCulture)` and a seven-name array indexed by `DayOfWeek`, so Tues and Thurs are exact. Governs R3.
- KTD4. **Counts keep their current meaning.** Emails and WhatsApps count every sent row yesterday including follow-ups, so the total equals the places used under the cap. Companies reached stays the distinct first-contact `lane|key` count including portal sends. Only the printed lines change. Governs R1, R4.

### Where each printed value comes from (R5)

| Printed | Source in the script |
|---|---|
| Scheduled date and day | `$Now.Date` through `Get-DayLabel`; `$Now` defaults to `Get-SgNow` (Singapore time) |
| Report date and day | `$Now.Date.AddDays(-1)` through `Get-DayLabel` |
| n | sum of `Get-RowWeight` over each reported lane's `Read-SendQueue` rows with channel email or WhatsApp and `due` on `$Now.Date` |
| cap | `Get-DailyCap $Now $WorkspaceDir` (27 or the active `cap-override.json`) |
| Companies reached | distinct `lane\|key` over yesterday's `sent` first-contact rows from `Read-SendLog` (follow-up files `email-N.txt` and `whatsapp2.txt` excluded) |
| Emails sent / WhatsApps sent | count of yesterday's `sent` rows per channel from `Read-SendLog` |
| Total | emails plus WhatsApps |
| Chat | `Send-MorningReport`: `REPORT_TO`, else `OWNER_MOBILE`, through `ConvertTo-ChatTarget` |

Lanes whose notify mode is `per-send` or `off` stay left out of every figure, as today.

---

## Implementation Units

### U1. Shared chat-target helper

- **Goal:** Group-or-mobile resolution lives in one function that notices and the report share.
- **Requirements:** R6, R8; KTD1.
- **Dependencies:** none.
- **Files:** `scripts/outreach-send/Send-WhatsApp.psm1`, `scripts/outreach-send/SendNotice.psm1`, `tests/send-whatsapp.tests.ps1`.
- **Approach:**
  1. Add and export `ConvertTo-ChatTarget` next to `ConvertTo-ChatId`.
  2. In `Get-NoticeChat`, replace the inline group test with a call to it.
- **Patterns to follow:** the existing `ConvertTo-ChatId` tests in `tests/send-whatsapp.tests.ps1`.
- **Test scenarios:**
  - A group id such as `120363000000000000@g.us` comes back unchanged.
  - A malformed group id throws.
  - The existing `tests/send-notice.tests.ps1` group-routing assertion still passes unchanged.
- **Verification:** `tests/send-whatsapp.tests.ps1` and `tests/send-notice.tests.ps1` pass.

### U2. New report text and Robins target

- **Goal:** The report prints the R1 layout and goes to `REPORT_TO`.
- **Requirements:** R1-R7; KTD2-KTD4.
- **Dependencies:** U1.
- **Files:** `scripts/outreach-send/MorningReport.psm1`, `tests/morning-report.tests.ps1`.
- **Approach:**
  1. Add `Get-DayLabel` (not exported).
  2. In `Get-MorningReport`, delete the follow-up, portal and reply counters and the `prospect-log.csv` read; keep the `reached` set, email and WhatsApp counters and the `going` sum.
  3. Build the text as the R1 lines joined with newlines, keeping blank lines; drop the `Where-Object { $_ }` filter that would remove them.
  4. Rewrite the did-not-run string to a bold report heading line followed by one plain line of the same wording.
  5. In `Send-MorningReport`, add the optional `-SettingsPath` and send to the chat KTD2 resolves.
  6. Refresh the file's header comment so it names the report chat.
- **Patterns to follow:** current fixture layout in `tests/morning-report.tests.ps1`.
- **Test scenarios:**
  - Fixture run (report day 2 Nov 2026, today 3 Nov 2026) equals the exact expected text: `*Scheduled today, 3 Nov 2026 (Tues): 2 of 27*`, a blank line, `*Outreach report for 2 Nov 2026 (Mon)*`, `Companies reached: 4`, `Total Emails + WhatsApp sent = 6`, a blank line, `* Emails sent: 3`, `* WhatsApps sent: 3`.
  - No line starts with `Follow-ups`, `Portal` or `Responses`.
  - `Get-DayLabel` returns Tues for a Tuesday and Thurs for a Thursday, and the other five as listed.
  - Did-not-run (missing stamp, and stamp before the report day) starts with `*Outreach report for 2 Nov 2026 (Mon)*`, contains `did not run`, and shows no counts.
  - A per-send lane's rows stay out of n and every count; all lanes left out still returns nothing.
  - With `$env:REPORT_TO` set to a group id, `Send-MorningReport` calls `/api/sendText` once with that `chatId` and the report text, writes no file, and adds nothing to `Get-SentToday`.
  - With `REPORT_TO` unset in the environment and `-SettingsPath` pointing at a fixture file that lacks it, the `chatId` is the `OWNER_MOBILE` chat.
  - With `REPORT_TO` set to a mobile, the chat id is the `@c.us` form.
  - Every `Send-MorningReport` test passes `-SettingsPath` or sets `$env:REPORT_TO`, so none reads the real settings file.
- **Verification:** `tests/morning-report.tests.ps1` passes.

### U3. Setup surfaces and docs

- **Goal:** The new setting is asked for and documented, and stale wording is replaced.
- **Requirements:** R6.
- **Dependencies:** U2.
- **Files:** `scripts/outreach-send/Set-SendSettings.ps1`, `docs/setup.md`, `docs/architecture.md`, `scripts/outreach-send/Send-MorningReport.ps1`.
- **Approach:**
  1. `Set-SendSettings.ps1`: add an optional `REPORT_TO` field after `OWNER_MOBILE` (Enter keeps it unset).
  2. `docs/setup.md` step 6 and `docs/architecture.md` line 33: replace the old report contents and target with the new ones.
  3. In the header comment of `Send-MorningReport.ps1`, replace "the owner" with the report chat.
- **Test expectation:** none -- a settings prompt and wording; `Test-SendSetup.ps1` keeps requiring `OWNER_MOBILE`, which stays the fallback.
- **Verification:** the docs describe the new format and the `REPORT_TO` setting.

---

## Verification Contract

| Check | Command | Covers |
|---|---|---|
| Report tests | `pwsh -NoProfile -File tests/morning-report.tests.ps1` | U2 |
| Chat-target and notice tests | `pwsh -NoProfile -File tests/send-whatsapp.tests.ps1` and `tests/send-notice.tests.ps1` | U1 |
| Local gate before any push | `pwsh -NoProfile -File <governance-repo>/scripts/Invoke-LocalCI.ps1 -Repo <repo-path>` | all |

## Definition of Done

- All three units done; every Verification Contract check passes.
- The printed text matches R1 exactly in the fixture test, and every value has an entry in the source table.
- No dead code from the dropped counters remains; word and line counts against `main` hold or fall.
- The change is on a branch with a pull request; nothing is pushed to `main`; the owner's real settings file is untouched.
- The final report tells the owner the `REPORT_TO` line to add, with the Robins group id.
