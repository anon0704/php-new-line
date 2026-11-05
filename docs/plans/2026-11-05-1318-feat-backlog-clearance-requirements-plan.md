---
title: One-time send backlog clearance
type: feat
date: 2026-11-05
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-brainstorm
execution: code
---

# One-time send backlog clearance

## Goal Capsule

- **Objective:** The roughly 127 email and WhatsApp sends missed from 1 to 5 Nov 2026 go out within about five days, after which sending is back at 27 a day with nothing left to undo.
- **Means:** a date-bounded cap override plus one large `/chain-run` with one review batch.
- **Product authority:** the owner. Every figure and choice below was settled by her in chat; nothing here reopens them.
- **Open blockers:** none. Questions for planning are listed at the end.

## Product Contract

### Summary

For about five days the daily cap is 54 instead of 27, across both lanes (`bca-contractors`, `job-portals`). One `/chain-run` prepares about 65 prospects and one review batch; the owner's single "yes" approves every item, portal answers included. When the window ends, the cap is 27 again without anyone doing anything.

### Problem Frame

Sends from 1 to 5 Nov were 3, 3, 2, 0 and 0 against a cap of 27, because no new packs were built. About 127 sends were missed. Both lanes have plenty of qualified companies (about 18,000 in BCA, about 1,250 in job portals), so supply is not the limit; the cap and the missing batch are. The cap is hard-coded at 27 in `scripts/outreach-send/SendLog.psm1` (`$script:DailyCap`) and applies only to email and WhatsApp.

### Key Decisions

- Rate is 54 a day for about 5 days, then 27 (`session-settled:` owner, chat). 54 here is the daily catch-up of 27 on top of the normal 27; the normal 27 a day keeps coming from the usual daily runs, so this build supplies only the catch-up half.
- No `lane.md` change and no permanent cap change (`session-settled:` owner, chat).
- The override is a small file in the workspace (`cap-override.json`, outside the repo, holding the cap and a from and until date). Recommended over an environment variable because it expires by date with no one remembering to unset it, and over a code constant because that needs a revert to end it.
- One `/chain-run` for everything, so one review batch (`session-settled:` owner, chat).

### Requirements

**Cap override**

- R1. Between its from and until dates the daily cap for email and WhatsApp is the override value; on every other day it is 27.
- R2. The override applies to all three places that read the cap: the send check, the day-by-day queue planning, and the cap shown in the morning report and per-send notices.
- R3. A missing, malformed or expired override file means 27, never an error that stops sending.
- R4. Portal, LinkedIn and call items stay uncapped, as today.

**Legal limit (Spam Control Act: more than 100 a day or more than 1,000 in 30 days)**

- R5. The override is ignored (cap 27) if its value is above 60 or its window is longer than 7 days.
- R6. A send is refused if the capped sends in the previous 30 days across all lanes, plus this one, would exceed 900. Any 30 days hold at most 5 days at 54 and 25 at 27, about 945, so this is a backstop; planning confirms it against the real logs (about 80 in the last 30 days) before the window opens.
- R7. The yearly line (10,000 a year, per the collateral-deployment plan R5) is checked once against the real send logs before the window opens and the result is reported to the owner; it gets no code. The same check confirms that the 30-day count plus the batch fits under 900, since planning does not read that backstop; if not, the batch shrinks.

**Production**

- R8. All production runs through one `/chain-run` invocation picking about 65 prospects across both lanes with the existing `-Count` and `-Keys`, producing one review batch.
- R9. The owner's single "yes" or "yes except ..." approves every item in the batch, portal answers and uploads included (auto-approval).
- R10. Every engine stage the run invokes defaults to Sonnet at medium effort.
- R11. Portal items appear in the review batch only; they are otherwise out of scope.
- R16. Within the one `/chain-run`, prospects are prepared in sequential work batches of 5, one prospect per sub-agent and never more than 5 agents at once. A batch must finish, with each pack passing the pack check, before the next starts; all batches feed the one review batch. An interrupted run resumes from each prospect's register status (about 13 batches for 65).

**Rules and process**

- R12. Autocompact at 75% is set in the owner's user-level settings only after she confirms the exact change (below).
- R13. Autonomous: the owner does not review this doc or the PR. Each review round has two independent reviewers (lane-specific content only in `lane.md`; each engine within its own job), cross-model reviewers included and bound by the same working rules. Findings rated P1 or P2 are fixed and re-reviewed in a loop until none remain; then simplification passes repeat until one finds nothing to cut (owner instruction of 2026-11-05, superseding the one-pass rule for this build).
- R14. Word and line counts against `main` hold or fall. After the window ends, the override code is removed in one revert so the net change is zero (see Outstanding Questions).
- R15. Branch, local CI, native review first, then one cross-model pass through `Invoke-CrossModelReview.ps1` (medium-or-higher findings only), verdict line in the PR body. When every check is green the PR is merged without waiting for the owner (her instruction of 2026-11-05).

### Autocompact change (R12)

Add one line to the `env` block of `~/.claude/settings.json`: `"CLAUDE_AUTOCOMPACT_PCT_OVERRIDE": "75"`. Nothing else in that file changes. Written only on her yes.

### Acceptance Examples

- AE1. Covers R1, R2, R3. On a day inside the window, the 28th email or WhatsApp is sent and the 55th is refused with "cap reached"; the morning report shows "of 54". On the day after the until date the 28th is refused and the report shows "of 27". Deleting the file mid-window drops to 27 with no error.
- AE2. Covers R5. An override file with cap 100, or a 10-day window, is ignored and the cap stays 27.
- AE3. Covers R6. With 880 capped sends in the previous 30 days, the 21st send of the day is refused though the day's cap is not reached.
- AE4. Covers R8, R9. One review batch of about 65 prospects is shown; the owner's "yes" approves all items and they are queued across the five days, 54 a day at most.

### Scope Boundaries

- Out: any `lane.md` change; any permanent cap change; the daily 27 runs that continue as normal; follow-up (Email 2, WhatsApp 2) limits, which stay at 7 a day; the Envirodynamics landline fix; portal sending work.
- Out: building new engine stages or skill changes. If planning finds a skill file must change, it goes through skill-creator.

### Outstanding Questions

**Deferred to Planning**

- How the 65 prospects split between the two lanes. Recommended: because only BCA-style email and WhatsApp use the cap, size the pick so capped messages come to about 127 to 135, and let portal prospects ride along without counting.
- Remove the override code after the window or keep it dormant. Recommended: remove, to hold the line-count rule (R14) and keep the cap single-valued; keeping it saves a re-add if another catch-up is ever needed.
- Whether the 900 line (R6) reads the send logs on every send or once per queue plan; planning picks the cheaper reading that is still checked on every send.
