---
title: Arm-B Hook Review - Plan
type: feat
date: 2026-11-10
topic: arm-b-hook-review
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# Arm-B Hook Review - Plan

## Goal Capsule

- **Objective:** The owner can approve, reject or send back for redraft any arm-B (hook test) item from one review file with one reply, while arm-A and all other items keep sending without her.
- **Means:** a sender script writes the review file and a number map; a chain function applies her `B ...` reply as named approvals (KTD1).
- **Product authority:** the owner; the hook test's first-50 rule and incident limit are hers and stay unchanged.
- **Stop conditions:** any change that lets a bare yes approve an arm-B item, lets an arm-B item take a cap place before approval, or shows message text to the chain assistant.
- **Who ships:** this branch ends as an open PR; the owner merges.

---

## Product Contract

### Summary

Arm-B items of a hook-test lane leave the main review batch. A script lists them, numbered B1, B2, ..., in one Markdown file per lane under the workspace `working/` folder, with each item's hook line, sourced fact and full text. The owner answers `B yes all`, `B yes except 3, 7` or `B 4: <note>`; the chain records each approved number as a named approval tied to the item's current version.

### Problem Frame

The hook test (`docs/plans/2026-11-10-1201-feat-aggressive-hook-ab-test-plan.md`, R7) makes the owner name the first 50 arm-B items, but the chain has no way to show her those items or take her answer in one go. Today a bare yes is refused on each arm-B item, so arm-B companies stall, and pasting each message into chat would put signature-bearing text in the chain assistant's context.

### Key Decisions

- **One script-built review file per lane, overwritten each run.** (session-settled: user-approved — chosen over the assistant pasting each arm-B message into chat: the assistant must never view signature-bearing text and the owner wants one place to read.) Governs R1–R4.
- **A script writes the file and a number map, returning only counts, numbers and company names.** (session-settled: user-approved — chosen over the assistant building the file itself: keeps message text out of the assistant's context.) Governs R1, R5.
- **One reply grammar: `B yes all`, `B yes except <numbers>`, `B <n>: <note>`.** (session-settled: user-approved — chosen over per-item replies or approving arm-B through the main yes: one reply, keeping named approval.) Governs R6–R9.
- **Arm-B review never holds up arm A.** (session-settled: user-approved — chosen over holding the whole batch until arm B is answered: arm-B review must not slow the autonomous flow.) Governs R10–R12.
- **Approval binds to the item's version; rejected items never send or switch arm; paused arm-B WhatsApps are not listed; the file continues past 50.** (session-settled: user-approved — chosen over stopping the file at 50 or switching rejected items to arm A: preserves test integrity.) Governs R3, R4, R9, R13, R14.

### Requirements

**Review file**
- R1. With the lane's hook test on, each review-batch build overwrites `<WORKSPACE_DIR>/working/hook-review-<lane>.md` listing the lane's pending arm-B items, numbered B1, B2, ... in one block each.
- R2. Each block shows company, channel and version, the hook line (the first body line) in bold, the `Hook fact:` and its source link from the prospect's `selling-case.md`, and the item's full text; a missing fact is shown as missing.
- R3. The header shows arm-B items approved out of 50 and arm-B WhatsApp incidents out of 3; at 50 it says the 50 are reached and the file continues.
- R4. An item whose version differs from the one last listed or last decided is listed again marked "changed - re-approve".
- R5. The script also writes `hook-review.csv` in the lane folder (number, item, version, content fingerprint, listed date; no text) and returns only counts, numbers, companies and channels.

**Owner's reply**
- R6. `B yes all` approves every listed number.
- R7. `B yes except 3, 7` approves every listed number except 3 and 7, which are rejected.
- R8. `B 4: <note>` asks for a redraft of item 4, whatever any yes line in the same reply says; it is neither approved nor plainly rejected, and collateral-prep redrafts it with the note.
- R9. Each approved number is recorded for every file of the item with `Add-Approval -Named` and note `named via hook-review <date>`, only if the item's content still equals the listed content (KTD7); otherwise the number is reported changed and not approved.
- R10. Arm-B items are never in the main batch, so its bare yes never approves one, before or after 50.

**Flow and edge cases**
- R11. Arm-B items are built and listed but never queued until approved, so they take no cap places, and an arm-B prospect waiting on review does not reduce the run's new picks; an approved item is queued and the sender plans it into the next free slot.
- R12. A run that ends with unanswered arm-B items still finishes; their prospect stays `pack-ready`.
- R13. A plainly rejected item is never listed or sent again and never switched to arm A; a redraft request is listed again only once its file changes (KTD3).
- R14. Once arm-B WhatsApp incidents reach the pause limit, arm-B WhatsApp items are not listed; arm-B emails still are.

### Acceptance Examples

- AE1. **Covers R6, R9.** Three items listed; `B yes all` writes named approved rows for each file (all three WhatsApp messages of a WhatsApp item) and `Get-UnapprovedItems` then returns none of them.
- AE2. **Covers R7, R13.** `B yes except 2` approves 1 and 3, rejects 2; the next build lists none of them.
- AE3. **Covers R4, R9.** Item 1's email is edited (or copied back from the mailbox with changes) after the file is built; `B yes all` approves 2 and 3, reports 1 changed; the next build lists 1 marked "changed - re-approve". An unedited draft copied back is still approved.
- AE4. **Covers R14.** With 3 arm-B WhatsApp incidents, the file lists the arm-B email but not the WhatsApp, and the header shows 3 of 3.
- AE5. **Covers R10.** After the review file is built, a bare `Add-Approval` on an arm-B item below 50 is still refused.

### Scope Boundaries

- Outside: arm-A review, other lanes' settings, changing the first-50 count or the incident limit, a chain-assistant view of message text.
- Deferred to Follow-Up Work: a prospect whose arm-B items are all rejected or dropped stays `pack-ready` and is rebuilt each run with nothing listed; a closing status for it is the owner's call.

---

## Planning Contract

### Key Technical Decisions

- KTD1. **The sender builds; the chain records.** `scripts/outreach-send/Write-HookReview.ps1` (called by outreach-send's "Chain run: build review batch") writes the review file and map; `Add-HookReviewAnswer` in `scripts/chain/Chain.psm1` parses the reply and calls `Add-Approval`, because only Chain.psm1 writes `approvals.csv`. Governs R1, R5, R6–R9.
- KTD2. **The map has one row per file.** A WhatsApp's messages share one number, so the reply approves every message file, matching `Test-Approved`. A `content` column holds the KTD7 fingerprint and a `listed` column keeps the date an item was first listed at its version, so the 7-day drop (Assumptions) needs no other store; dropped rows stay with an empty number so they are reported once. Governs R5, R9.
- KTD3. **Pending means `Get-UnapprovedItems` returns it and its latest decision is not a plain rejection.** A latest `rejected` row whose note starts `redraft:` is pending again only once the file's version differs. Items are every outbox file of arm-B companies at `pack-ready` (email, WhatsApp, LinkedIn — all are gated by `Add-Approval`), WhatsApp continuation messages grouped under their first file; portal answers stay in the main batch. Governs R1, R4, R13.
- KTD4. **One owner for each count.** Extract `Get-ArmBApproved` (count and limit) from `Add-Approval` and `Get-HookPause` (count, limit, paused) from `Test-HookPaused`; both the gates and the header use them. `Get-ArmBApproved` counts a multi-message WhatsApp once, as the hook-test plan's R7 says. Governs R3, R14.
- KTD5. **The hook fact is a fixed line.** collateral-prep writes `Hook fact: <fact> Source: <url>` under `## Hook (arm B)` in `selling-case.md`; the script matches the first such line. Governs R2.
- KTD6. **The chain assistant never opens the review file.** Skills pass only the script's returned fields; the review file path is given to the owner. Governs R5.
- KTD7. **Approval compares content, not bytes.** The map also stores a content fingerprint per file (To, Subject, Attachment bytes and body as `Read-Outbox` reads them, line endings normalised). Copy-back rewrites the file even when the draft is unedited, so the byte version alone would report every email changed; the fingerprint passes an unedited copy-back and catches any real edit, and the approval row records the file's version after copy-back. Governs R4, R9.
- KTD8. **Arm-B prospects waiting on review do not count against new picks.** `Get-ChainBatch` leaves `pack-ready` arm-B prospects out of the `NewPicksNeeded` count while the test is on, so waiting on the owner never starves arm A. Governs R11.

### High-Level Technical Design

```mermaid
flowchart TB
  CP[collateral-prep: pack + Hook fact line] --> BRB[outreach-send build review batch]
  BRB -->|outbox files, drafts| WHR[Write-HookReview.ps1]
  WHR -->|text| MD[working/hook-review-lane.md - owner reads]
  WHR -->|number,item,version,listed| CSV[lanes/lane/hook-review.csv]
  WHR -->|counts, numbers, companies| CR[chain-run summary]
  CR -->|owner: B yes all / except / n: note| CB[copy back arm-B emails]
  CB --> HRA[Add-HookReviewAnswer]
  CSV --> HRA
  HRA -->|version matches| AP[Add-Approval -Named]
  HRA -->|redraft| CP
  AP --> Q[Add-ToSendQueue: next free slot]
```

### Assumptions

- `B yes all` counts as the owner naming each listed item.
- After 50 approved, arm-B items still go through the review file until the owner says stop; `Add-Approval` would accept a bare yes then, but the skills keep routing arm-B items here.
- An item listed for 7 days at the same version without an answer drops off the list and is reported once; editing it lists it again.
- A rejected item with no note is dropped, not redrafted.
- A `B ...` reply is applied against the current `hook-review.csv` before any new build in that chain run, and within 24 hours of `Start-ChainRun` (the existing `Add-Approval` marker).
- "Stop building" arm-B WhatsApps at the pause means they are not listed or queued; collateral-prep still drafts them, since the pack check is unchanged.

---

## Implementation Units

### U1. Shared counts

- **Goal:** `Get-ArmBApproved` and `Get-HookPause` own the two counts.
- **Requirements:** R3, R14; KTD4.
- **Files:** `scripts/chain/Chain.psm1`, `scripts/outreach-send/SendQueue.psm1`, `tests/chain.tests.ps1`, `tests/send-queue.tests.ps1`.
- **Approach:** move the count out of `Add-Approval` and `Test-HookPaused`; export both; behaviour of the gates unchanged except a multi-message WhatsApp counts once. Apply KTD8 in `Get-ChainBatch` (R11).
- **Test scenarios:**
  - 49 approved single-file items plus one 3-message WhatsApp: count is 50, a bare yes on the next arm-B item is accepted.
  - Existing first-50 and pause tests still pass.
  - Test off: pause count reports not paused.
  - Target 3, one arm-B and one arm-A prospect at `pack-ready`: `NewPicksNeeded` is 2; test off, it is 1.
- **Verification:** chain and send-queue tests pass.

### U2. Review file script

- **Goal:** `Write-HookReview.ps1 -LaneDir <lane>` writes the review file and map and returns counts only.
- **Requirements:** R1–R5, R13, R14; KTD2, KTD3, KTD5–KTD7. **Depends on:** U1.
- **Files:** `scripts/outreach-send/Write-HookReview.ps1`, `tests/hook-review.tests.ps1`.
- **Approach:** read the register and arms, pick pending items per KTD3, number them, carry `listed` from the previous map, write both files, return `Path, Listed, Changed, Approved, FirstN, Incidents, PauseAt, Paused, Items (number, company, channel, changed), Dropped, MissingFact`. Test off or no arm-B items: write nothing, return zero.
- **Test scenarios (invented temp lane):**
  - Arm-B company 1 (email, 2-message WhatsApp), arm-B company 2 (LinkedIn, email) and one arm-A company: four items B1–B4, arm-A absent, the WhatsApp's two message files share one number in the map.
  - Block shows the bold first body line and `Hook fact` with source; a company without the line shows the fact as missing and is in `MissingFact`.
  - Return object holds no message text.
  - Item approved at an old version is listed marked changed (AE3).
  - Plain-rejected item is not listed; redraft-rejected item is not listed until its file changes (AE2).
  - 3 arm-B WhatsApp incidents: WhatsApp absent, header 3 of 3 (AE4).
  - 50 approved: header says reached, items still listed.
  - Listed 8 days ago at the same version: dropped and reported once, not on the next run.
  - Test off: no file written.
- **Verification:** `tests/hook-review.tests.ps1` passes.

### U3. Reply handling

- **Goal:** `Add-HookReviewAnswer -LaneDir <lane> -Reply <text>` applies the owner's `B ...` reply.
- **Requirements:** R6–R10, R13; KTD1, KTD2. **Depends on:** U2.
- **Files:** `scripts/chain/Chain.psm1`, `tests/hook-review.tests.ps1`.
- **Approach:** parse every line first; any line that is not one of the three forms, or a number not in the map, throws before writing. Then per number, a note winning over any yes line: redraft (`rejected`, note `redraft: <note>`), plain reject (`rejected`, note `rejected via hook-review <date>`), or approve (`approved -Named`, note `named via hook-review <date>`) when every file's content matches per KTD7; otherwise report changed. It runs after the chain's copy-back of the approved emails. Return `Approved` (number, key, folder, channel, file), `Rejected`, `Redraft` (number, folder, file, note), `Changed`.
- **Test scenarios:**
  - `B yes all` on three items approves every file (AE1).
  - `B yes except 2` approves 1 and 3, rejects 2 (AE2).
  - `B yes except 3` plus `B 3: shorter opener` records 3 as redraft, not plain rejection.
  - A file edited after the build: its number is in `Changed` with no row written (AE3).
  - An email file rewritten with the same To, Subject and body but CRLF endings: approved, the row carries the new version.
  - `B yes all` plus `B 2: warmer`: 2 is redraft, 1 and 3 approved.
  - `B yes some`, `B 9: x` with no B9, or a reply without a chain-run marker: throws, no rows written.
  - Bare `Add-Approval` on an arm-B item is still refused below 50 (AE5).
- **Verification:** tests pass; approvals rows carry the notes above.

### U4. Skill wiring

- **Goal:** collateral-prep writes the fact line, outreach-send runs the script, chain-run lists arm-B items apart and applies `B` replies.
- **Requirements:** R2, R8, R10–R12; KTD5, KTD6. **Depends on:** U2, U3.
- **Files:** `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/outreach-send/SKILL.md`, `.claude/skills/chain-run/SKILL.md`.
- **Approach:** through the skill-creator skill for structure only.
  1. collateral-prep step 5: replace the arm-B sentence with the `Hook fact:` line rule.
  2. outreach-send "build review batch": write outbox files only for items `Get-UnapprovedItems` returns; with the hook test on, run `Write-HookReview.ps1` and return arm-B items only as its fields.
  3. chain-run: summary leaves arm-B items out and names the review file and the three reply forms; a `B` reply copies back the approved arm-B emails, calls `Add-HookReviewAnswer`, queues the approved items as step 5, and dispatches collateral-prep for each redraft; description triggers on a `B ...` reply. No lane-specific wording.
- **Test expectation:** none -- skill text; the reviewers check engine boundaries and lane content.

---

## Verification Contract

- `pwsh -NoProfile -File tests/<name>.tests.ps1` for `hook-review`, `chain`, `send-queue`, `hook-arm`, `control-log`.
- `Invoke-LocalCI.ps1 -Repo <worktree>` before push.
- Two independent reviewers per round: lane-specific content only in `lane.md`; each engine within its own job.

## Definition of Done

- New and existing tests and the local gate pass on the final commit; tests use invented temp data only.
- Skill word and line changes are reported against `main`.
- No outreach ran, nothing was sent, no workspace prospect file was read, nothing is merged.

## Risks

- Renumbering: a build between the owner reading the file and answering would remap numbers; the version check catches text changes but not a swap of two items with unchanged text. Mitigated by one runner per lane and applying a `B` reply before any new build.
- The first-50 gate still relies on the chain passing `-Named` only through `Add-HookReviewAnswer`.
