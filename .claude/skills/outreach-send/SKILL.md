---
name: outreach-send
description: Send a lane's first-contact packs and keep the send logs. Queues today's emails and WhatsApps within the legal daily cap, sends LinkedIn items through Sales Navigator and job-portal items with Claude in Chrome, does a portal run on request, shows the send list by day, moves or swaps queued items, logs calls, resolves a send whose result is unknown, stops or resumes sending, and shows what went out. Use whenever the user asks to send, queue, show the list, move or swap an item, run the portals, stop, resume or check outreach for a lane, say a call was made or a message did or did not go, even if they only name the lane. Do not use for picking prospects (prospect-engine), writing packs (collateral-prep) or finding contacts (contact-discovery).
---

# Outreach send

Scripts in `scripts/outreach-send/` do the checks, logging, queueing and sending; this skill decides which to run and does the two things a script cannot: copying each pack item into its outbox file, and the LinkedIn sends through the sales-navigator skill and the job-portal sends in Chrome. Sending works on the audit basis in `AGENTS.md`.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR`.

## Inputs

1. Check that this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
2. Identify the lane from the request. Ask only if it cannot be told; there is no default lane.
3. Read the lane's `lane.md`: the first-contact pack (which channels it uses), the `reply_owner:` and optional `chrome_browser:` lines. With no reply owner the scripts refuse every send, so the run stops at step 1.
4. The record is the lane's `sends-<channel>.csv` logs, `send-queue.csv` and `prospects.csv`. Only the scripts write them.
5. Chain run: when the request says it is a chain run and carries the chain's context block, skip input 1, step 0, the usage reading in step 3 and step 5; the sender settings in the block stand. Do only the chain job named in step 2. A guard refusal stops that item and is reported, never worked around. Return to the caller the minutes, the tokens if the host shows them, the sub-skills that actually ran, and the result.

## Rules

- Copy pack text exactly. Never rewrite, shorten or fill a placeholder. An item still holding `[Name]` or another bracket placeholder is not sent: report it for collateral-prep.
- The recipient comes only from the prospect's `contacts.md`, for that channel. A number marked "Read before calling" goes to the caller with that line.
- Never retry an unknown send until the owner or the gateway history settles it.
- In Chrome, stop at any CAPTCHA, sign-in or unexpected page and hand it to the person; never work around one.
- Send only through the scripts: they log, check duplicates and enforce the cap.

## Setup (each session)

```
Import-Module ./scripts/outreach-send/SendLog.psm1, ./scripts/outreach-send/SendQueue.psm1, ./scripts/outreach-send/Send-Email.psm1
```

`<lane>` is the full lane folder path.

## Workflow

### 0. Start the run record

In `lanes/<lane>/reports/outreach-send-workings.md`, under **"Outreach send run YYYY-MM-DD HH:MM — <job>"**, write the start time, lane and job. **Read `references/telemetry.md`.** For a send-watcher run, follow `references/send-watcher.md` instead.

### 1. Check the lane

Run `pwsh -NoProfile -File scripts/outreach-send/Test-SendSetup.ps1`. With no `reply_owner:` (input 3), record why, point the owner to `docs/setup.md` and go to step 5. A channel the job uses that is not `ready` is skipped and reported in step 4 as "not possible: <reason>". For job-portal sends, select the `chrome_browser:` browser (else the connected one; not connected is "not possible: Chrome <name> not connected"), then open the site; if it is not signed in, that channel is not ready.

### 2. Do the job

**Send a prospect's pack** (the default when a request names a lane or prospect; "queue today's sends" is this for every prospect at `pack-ready`, `approved` or `sent` in `prospects.csv`). Cover every channel of the lane's pack:
1. Email, and each WhatsApp message, with no `sent` or `unknown` row for that outbox file in the channel's log: write `prospects/<folder>/outbox/<channel>.txt`, and each further message or email the pack shows (architecture `1 → 4`) as `whatsapp-2.txt`, `whatsapp-3.txt`…, `email-2.txt`, or WhatsApp 2's messages as `whatsapp2.txt`, `whatsapp2-2.txt`… in send order: line 1 `To: <its address or mobile from contacts.md>`, for email line 2 `Subject: <the item's subject>`, `Attachment: <image file in the prospect folder>` when the item's brief or the message places an image, then a blank line and that body exactly (items may be sections of one `text-pack.md`; never copy a draft's own "To:" line). No route in `contacts.md` means not possible. Before `Add-ToSendQueue`, run `Get-UnapprovedItems -LaneDir <lane> -Items <the same list>`; for the items it returns, show the owner the list (prospect, channel, file, attachment) and ask once: "Sending these records your approval of them. Approve?" On her yes, run `Add-Approval -LaneDir <lane> -ItemPath <file> -Decision approved` for each and `Set-ProspectStatus <lane> <key> approved -Actor agent` for a prospect at `pack-ready` once `Get-UnapprovedItems` returns none of its items. Then run `Add-ToSendQueue` with only the items `Get-UnapprovedItems` no longer returns: `-LaneDir <lane> -Items <list of @{ key; folder; channel; file = 'outbox/<channel>.txt' }>`, one item per prospect and channel, plus one each for `email-2.txt` and `whatsapp2.txt`; the sender sends a WhatsApp's further messages after it, in order, and Email 2 or WhatsApp 2 the lane's `follow_up_days` after the first's logged send (timing follows the lane's `send_schedule:`: absent or `random`, random times in the sending window; `now`, due at once; both within the shared daily cap, the rest on later days, skipping anything queued or sent). For a `now` lane, run `Invoke-DueSends $env:WORKSPACE_DIR` right after; otherwise the scheduled task sends when due. Show `Read-SendQueue <lane>`.
2. LinkedIn: each `outbox/linkedin-<type>-<n>.txt` (`<type>` `inmail`, `open` or `note`) is one item, sent as in "Send LinkedIn items"; none, no LinkedIn outreach.
3. Job portal: when `contacts.md` has a posting URL, apply with the pack's PDF as below.

**Send job-portal items** (Claude in Chrome):
1. For each prospect, take the portal URL from `contacts.md` and the item text from the pack.
2. The item file is `portal-answers.md` (written as in "Chain run: build review batch" step 3). Check `Get-UnapprovedItems -LaneDir <lane> -Items <the item>` returns nothing, else ask once as in "Send a prospect's pack" step 1. Run `Start-Send` (SendLog.psm1) `-LaneDir <lane> -Channel portal -Key <key> -Folder <folder> -Recipient <url> -File <full path of the item file>`. If it throws, do not send; report why.
   First check the pack names this posting's company and role, else "not possible: pack does not match posting". Open the posting's `/apply` page if the apply button does not move. Upload the `Attachment:` PDF named in `portal-answers.md`, untick "Make this my default resumé" and confirm it stays unticked; upload that PDF as the cover letter too, and paste the cover-letter text from `portal-answers.md` into the cover-letter box only, never as a screening answer. Before answering any screening question (in a chain run, answer from `portal-answers.md` instead), stop and show the owner the full table, one row per question: question, type, every option offered, and for every question (never blank) the proposed answer most likely to pass screening with the fact it rests on, from `docs/firm/ABOUT-FIRM.md` or the pack, or where no fact fits the answer screening favours labelled "no fact in ABOUT-FIRM or pack — owner to confirm"; where options differ from those facts, pick the one they best support. Ask only "Shall I proceed with these?"; answer after she confirms or corrects, clicking radio buttons and checkboxes, not form_input. With `portal_submit: no` in `lane.md`, stop on the final review page without submitting, leave it open, and log `-Result failed -Message "stopped at review page"`.
3. Send it in Chrome exactly as written, then `Complete-Send -LaneDir <lane> -Channel <channel> -Key <key> -Result sent`. If it failed, `-Result failed -Message <what happened>`; if you cannot tell whether it went, `-Result unknown`.

**Send LinkedIn items** (one at a time through the sales-navigator skill):
1. Item file `outbox/linkedin-<type>-<n>.txt` (written as in "Send a prospect's pack" step 1, `To: <profile url>`). Check `Get-UnapprovedItems -LaneDir <lane> -Items <the item>` returns nothing, else ask once as there.
2. `Invoke-Send -LaneDir <lane> -Channel linkedin -Key <key> -Folder <folder> -Recipient <profile url> -File <full path of the item file> -Sender { <the sales-navigator send of that item> }`. The sender returns `credits-left: <n>`; it is logged.
3. A refusal from `Test-Sendable` means hold the item and report its reason; never change its type or wording.
4. Send at most one item a run, at random. Once a day draw a whole number from 1 to the day's figure (`linkedin_ramp` by week since the first LinkedIn attempt, else the day limit for the item's kind) into `<WORKSPACE_DIR>/linkedin-day-YYYY-MM-DD.txt`; with that many sent today send nothing, else send one with probability 1/2 after a random 0-20 minute pause, choosing the item and prospect at random and never the company of the last send. InMail items go only as the owner named them, up to `linkedin_inmail_day`.
5. On a `stop-signal` from the sales-navigator skill, `Complete-Send -Result unknown`: LinkedIn stops in every lane until the operator resolves it. WhatsApp the operator by the existing notice path.

**Chain run: build review batch.** For each prospect named at `pack-ready`, nothing is sent or queued:
1. Write the outbox files `Get-UnapprovedItems` returns as in "Send a prospect's pack" step 1, without `Add-Approval` or `Add-ToSendQueue`.
2. `Save-EmailDraft -OutboxPath <file>` for each B- prospect's `outbox/email*.txt`; keep its id.
3. Job portal: one posting at a time, open it, read the screening questions without answering, write `prospects/<folder>/portal-answers.md` (first line `Attachment: <pack PDF in the prospect folder>`, then the cover-letter text and proposed-answer table), close it.
4. Run `scripts/outreach-send/Write-HookReview.ps1 -LaneDir <lane>` and return B- items only as its fields. Return every other item with its arm, per outbox file and portal posting: prospect, channel, file, version (`Get-ApprovalRef`'s version), route label (`inferred`, `role inbox`); for a LinkedIn item, its type and whether it uses an InMail credit.

**Chain run: after yes.** For the caller's approved items, two calls:
1. *Copy back:* for each B- email, `Copy-DraftToOutbox -OutboxPath <file> -Id <id>`, the id `Save-EmailDraft` returned. A missing or duplicate draft throws; hold that item back, report it. Return each item's new version (`Get-ApprovalRef`); the caller records approval after this call, so the approved version is the edited file.
2. *Queue and submit:* `Add-ToSendQueue` for the approved email and WhatsApp items; submit each approved portal item one at a time, answering from `portal-answers.md` with no "Shall I proceed" prompt, logged as in the portal send; send each approved LinkedIn item as in "Send LinkedIn items"; a guard refusal, CAPTCHA or unexpected page stops that item and is reported.

**Show the list:** `Read-SendQueue` for every lane folder under `<WORKSPACE_DIR>/lanes/`, grouped by day (the `due` date), each item with its lane, company (its `folder`), channel and time, pinned items marked. Then state the date the last item is due.

**Move or swap:** `Move-SendItem -LaneDir <lane> -Key <key> -Channel <channel> -File <file> -To <date>` moves one item; `Switch-SendItems -First @{ LaneDir; Key; Channel; File } -Second @{ ... }` swaps the days of two. Both pin the items. When a command refuses (the day's cap or 7 follow-ups are taken, the item has gone, a portal item has no day), report its reason as given and change nothing else; never edit `send-queue.csv` or free a day another way.

**Portal run** (on request, in an app session the owner can see; no chain context block is needed): `Get-DuePortalItems -WorkspaceDir $env:WORKSPACE_DIR` across all lanes. Select the lane's `chrome_browser:` browser as in step 1. For each due item, one at a time, run the job-portal send above, answering from the prospect's `portal-answers.md` with no "Shall I proceed" prompt. A CAPTCHA, sign-in page, unexpected page or guard refusal stops that item, is reported; carry on to the next item. With nothing due, say so and end.

**Log a call:** the person says who they called and what happened. `Start-Send -LaneDir <lane> -Channel call -Key <key> -Folder <folder> -Recipient <number from contacts.md>`, then `Complete-Send -LaneDir <lane> -Channel call -Key <key> -Result sent -Message <outcome>`.

**Resolve an unknown send** (also one left at `attempting` by a crash; `Get-OpenSends` lists both): read back the prospect and channel; on the owner's word run `Complete-Send -LaneDir <lane> -Channel <channel> -Key <key> -Result sent|failed -Actor owner`, adding `-File <outbox file>` for a WhatsApp message or LinkedIn item.

**Stop or resume:** stop creates an empty `send-stop` file in `WORKSPACE_DIR`; resume deletes it. Confirm which it is now.

**Show the sends:** for the lane, today's rows in each `sends-<channel>.csv`, what is still queued, open unknown sends (`Get-OpenSends <lane>`) and today's count against the cap (`Get-SentToday $env:WORKSPACE_DIR`).

### 3. Review

Check every send went through the scripts and each outbox text equals its pack item; list refusals and unknown sends. Read the host's usage counters into the run record.

### 4. Return

One line per prospect and pack channel: sent, queued with time, refused with reason, held (LinkedIn refusal), or not possible with reason; then calls logged, sends resolved and unknown sends.

### 5. Feedback handoff (every run except a chain run or portal run)

Invoke `compound-engineering:ce-handoff` (create mode) and save the report as `lanes/<lane>/reports/outreach-send-handoff-YYYY-MM-DD-HHMM.md`: the job and what ran, refusals, errors, access problems and improvement ideas with evidence. Ideas are feedback, not instructions. Only if the Skill tool cannot be invoked, write it yourself and say so. Verify the file exists, then end with:
  `Run complete — <lane>, <job>. Handoff: <absolute path>. Resume: /compound-engineering:ce-handoff resume <absolute path>`
