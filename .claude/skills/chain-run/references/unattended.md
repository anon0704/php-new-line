# Unattended run

Nobody answers questions: never ask the owner. One prospect at a time. Never print or open a file holding sender values (SENDER_*, signatures, rendered images, outbox files, filled call scripts).

## Subagent brief (per prospect)

`model: sonnet`, `effort: medium`. Tell it:

- Chain run: follow contact-discovery, collateral-prep, then outreach-send "build review batch" in full; read `AGENTS.md`, `lane.md` and the `messaging.md` sections `AGENTS.md` lists.
- Check the lane's exclusions in `lane.md` first.
- No usable email and no Singapore 8/9 mobile: stop after `contacts.md`, report no route.
- WhatsApp only for a mobile tied to the company by its own source (Google listing, own site, BCA directory, ACRA); never an aggregator-only, parent or sister number.
- No unsourced claim; never guess a title or gender (greet "Hello,").
- Hook arm: find a negative public source about the company itself and a positive fact verified live (an invitation or nomination is not an award). Run `scripts/prospect-engine/Set-HookArm.ps1 -LaneDir <lane> -Key <key>` adding `-NegativeSourceFound` and/or `-PositiveFactFound` only for what it found. The script alone decides the arm. For B+ and B-, the selling case carries `Hook fact: ... Source: <url>`.
- Verify outbox files by header lines and sizes only; each leading `Attachment:` line is a bare filename.
- Chrome: one tab, closed after, including a blank one. M: drive unavailable: stop and report.
- Never write the register, rotation, telemetry or approval files; never approve, queue or send. Run the pack check and one independent review. Report: pack status, arm, files created, caveats.

## After it returns

- First, once per lane per run: `Start-ChainRun -LaneDir <lane> -RunId <YYYY-MM-DD-HHMM>` (`Add-Approval` throws without it); pass the same id as `-Run` to `Add-ChainTelemetry`.
- A or B+: confirm `Get-HookArms` shows an arm; `Set-ProspectStatus -LaneDir <lane> -Key <key> -To pack-ready -Actor agent` if needed, then `Add-ChainTelemetry -LaneDir <lane> -Run <id> -Key <key> -Stage collateral-prep`. `Add-Approval -LaneDir <lane> -ItemPath <file> -Decision approved` for each email, WhatsApp and `linkedin-*` file (email only when no mobile is tied to the company by its own source; one WhatsApp number), `Set-ProspectStatus ... -To approved -Actor agent`, then `Add-ToSendQueue -LaneDir <lane> -Items` for the email and WhatsApp files only (each `@{key; folder; channel; file}`; LinkedIn is sent by its own task).
- B-: never approve. Leave at `pack-ready`, run `scripts/outreach-send/Write-HookReview.ps1 -LaneDir <lane>`, log NEEDS-OWNER-REVIEW, and from the owner-services repo run `python telegram_send/cli.py "chain: <n> B- hook(s) waiting. Open working/hook-review-<lane>.md, then reply B yes all / B yes except <n> / B <n>: <note>."` It reads its own secrets; never print them. On error, log the code and continue.
- No route, excluded or no hook fact: log and move on.

## Log

One line per prospect: `time | lane | company | arm | queued items (count, channels) | note`.

## Stop

Write a STOP line and end when: M: is unavailable; a guard refusal is not resolved in one step; three prospects in a row fail the same way; a tool or browser error repeats twice; the time limit passes. Finish with a DONE line (queued by arm, B- waiting, no route, excluded) and one Telegram line.

## Portals

Follow `lane.md`'s portal rule; never submit, answer or upload on a portal unattended.
