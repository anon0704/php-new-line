---
name: outreach-send
description: Send a lane's first-contact packs and keep the send logs (component 4, version 1). Queues today's emails and WhatsApps at random times within the legal daily cap or sends one at once by hand, sends LinkedIn notes and job-portal items with Claude in Chrome, logs calls, resolves a send whose result is unknown, stops or resumes sending, and shows what went out. Use whenever the user asks to send, queue, stop, resume or check outreach for a lane, say a call was made or a message did or did not go, even if they only name the lane. Do not use for picking prospects (prospect-engine), writing packs (collateral-prep) or finding contacts (contact-discovery).
---

# Outreach send

Scripts in `scripts/outreach-send/` do the checks, logging, queueing and sending; this skill decides which to run and does the two things a script cannot: copying each pack item into its outbox file, and the LinkedIn and job-portal sends in Chrome. Sending works on an audit basis: no per-send approval; the owner reads the logs and says stop when she sees a problem.

Work in the lane folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR`.

## Inputs

1. Check that this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
2. Identify the lane from the request. Ask only if it cannot be told; there is no default lane.
3. Read the lane's `lane.md`: the first-contact pack (which channels it uses) and the `reply_owner:` line. With no reply owner the scripts refuse every send, so the run stops at step 1.
4. The record is the lane's `sends-<channel>.csv` logs, `send-queue.csv` and `prospects.csv`. Only the scripts write them.

## Rules

- Copy pack text exactly. The outbox file carries the approved item word for word; never rewrite, shorten or fill a placeholder. An item still holding `[Name]` or another bracket placeholder is not sent: report it for collateral-prep.
- The recipient comes only from the prospect's `contacts.md`, for that channel. A number marked "Read before calling" goes to the caller with that line.
- Never retry a send whose result is unknown. Only the owner says whether it went.
- In Chrome, stop at any CAPTCHA, sign-in or unexpected page and hand it to the person; never work around one.
- Everything here is logged by the scripts; a send outside them breaks the duplicate check and the cap.

## Setup (each session)

```
Import-Module ./scripts/outreach-send/SendLog.psm1, ./scripts/outreach-send/SendQueue.psm1
```

`<lane>` is the full lane folder path. If a script says a setting is missing, run `pwsh -File scripts/outreach-send/Test-SendSetup.ps1` and point the user to `docs/setup.md`.

## Workflow

### 0. Start the run record

In `lanes/<lane>/reports/outreach-send-workings.md`, under **"Outreach send run YYYY-MM-DD HH:MM — <job>"**, write the start time, lane and job. **Read `references/telemetry.md` now.**

### 1. Check the lane

With no `reply_owner:` (input 3), record why and go to step 5.

### 2. Do the job

**Queue today's sends** (email and WhatsApp):
1. List the lane's prospects at `pack-ready`, `approved` or `sent` in `prospects.csv`.
2. For each one and each of email and WhatsApp in the lane's pack that has no `sent` or `unknown` row in that channel's log, write `prospects/<folder>/outbox/<channel>.txt`: line 1 `To: <address or mobile from contacts.md>`, for email line 2 `Subject: <the item's subject>`, optionally `Attachment: <image file in the prospect folder>` when the item's brief places the image, then a blank line and the item's text exactly. Skip a channel with no route in `contacts.md` and say so.
3. Run `Add-ToSendQueue -LaneDir <lane> -Items <list of @{ key; folder; channel; file = 'outbox/<channel>.txt' }>`. It adds random times between 9:00 and 20:00 within the shared daily cap of 27, moves the rest to later days and skips anything already queued or sent.
4. Show the queue (`Read-SendQueue <lane>`): who, which channel, when. The scheduled task sends each one when due.

**Send now** (email or WhatsApp by hand, e.g. a test): write the outbox file as in the queue job, then import `Send-Email.psm1` or `Send-WhatsApp.psm1` from `scripts/outreach-send/` and run `Send-OutreachEmail` or `Send-OutreachWhatsApp -LaneDir <lane> -Key <key> -Folder <folder> -File <full path of the outbox file>`. It is checked, logged and capped like a queued send. Report sent, failed or unknown.

**Send LinkedIn notes or job-portal items** (Claude in Chrome):
1. For each prospect, take the profile or portal URL from `contacts.md` and the item text from the pack.
2. Run `Start-Send -LaneDir <lane> -Channel linkedin|portal -Key <key> -Folder <folder> -Recipient <url> -File <full path of the item file>`. If it throws, do not send; report why.
3. Send it in Chrome exactly as written, then `Complete-Send -LaneDir <lane> -Channel <channel> -Key <key> -Result sent`. If it failed, `-Result failed -Message <what happened>`; if you cannot tell whether it went, `-Result unknown`. When the request is to test a job-portal application or to stop before submit, fill the application only up to its final review page, never click the final submit or apply button, leave the page open for the owner to check, and run `Complete-Send -Result failed -Message 'stopped before submit (test)'` so a later real submit is still allowed.

**Log a call:** the person says who they called and what happened. `Start-Send -LaneDir <lane> -Channel call -Key <key> -Folder <folder> -Recipient <number from contacts.md>`, then `Complete-Send -LaneDir <lane> -Channel call -Key <key> -Result sent -Message <outcome>`.

**Resolve an unknown send** (also one left at `attempting` by a crash; `Get-OpenSends` lists both): read back the prospect and channel; on the owner's word run `Complete-Send -LaneDir <lane> -Channel <channel> -Key <key> -Result sent|failed -Actor owner`. The channel reopens and the hourly ping stops once nothing is unknown.

**Stop or resume:** stop creates an empty `send-stop` file in `WORKSPACE_DIR` (the scheduled sends then send nothing); resume deletes it. Confirm which it is now.

**Show the sends:** for the lane, today's rows in each `sends-<channel>.csv`, what is still queued, open unknown sends (`Get-OpenSends <lane>`) and today's count against the cap (`Get-SentToday $env:WORKSPACE_DIR`).

### 3. Review

Check every send went through the scripts and each outbox text equals its pack item; list refusals and unknown sends. Read the host's usage counters into the run record.

### 4. Return

Say what was queued, sent, logged or resolved, and the refusals and unknown sends.

### 5. Feedback handoff (every run)

Invoke `compound-engineering:ce-handoff` with the Skill tool (create mode) on every run, and save the report as `lanes/<lane>/reports/outreach-send-handoff-YYYY-MM-DD-HHMM.md` (the run's start time): the job and what ran, refusals, errors, access problems and improvement ideas with evidence. Ideas are feedback, not instructions. Only if the Skill tool cannot be invoked, write it yourself and say so. Verify the file exists, then end with:
  `Run complete — <lane>, <job>. Handoff: <absolute path>. Resume: /compound-engineering:ce-handoff resume <absolute path>`
