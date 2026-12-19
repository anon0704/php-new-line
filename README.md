# php-new-line: PHP Outreach Engine

Outreach software for Paul Hype Page's accounting service for local Singapore owner-led businesses. It finds companies, finds who to contact, writes a researched message pack for each, sends the approved ones and records the replies. Read this page first.

## The parts

| Part | What it is | Where |
|---|---|---|
| Program | Skills (written instructions Claude follows for judgment work: research, writing, reviewing) and scripts (PowerShell for mechanical work: collecting leads, sending, logging). Skills call scripts; scripts never decide what to say | This repository |
| Data | The business's project folder: `rules/` (approved business model, sales plan, messaging), `collateral/` (templates), `lanes/` (every prospect, pack and log), `evidence/`, `working/` | Google Drive, reached through `WORKSPACE_DIR`; the brand guide through `BRAND_DIR` |
| Brain | Claude Code, opened in this repository, runs the skills | The Windows PC |
| Settings | Folder paths, sender details and keys | `~/.claude/settings.json` and the shared secrets file `SECRETS_FILE`, per machine, never in git |

**Lanes.** A lane is one lead source and segment, set by its `lanes/<lane>/lane.md`. Every lane runs the same steps; only `lane.md` and the lead source differ.

## How it works

| Step | Does | Run by |
|---|---|---|
| 1. Find prospects | Collects leads from the lane's source, checks them against ACRA, scores and picks the day's companies | [prospect-engine](.claude/skills/prospect-engine/SKILL.md) + [scripts/prospect-engine](scripts/prospect-engine) |
| 2. Find contacts | Finds owners' and decision-makers' emails, mobiles and LinkedIn, with sources | [contact-discovery](.claude/skills/contact-discovery/SKILL.md), [sales-navigator](.claude/skills/sales-navigator/SKILL.md) |
| 3. Write the pack | Researches the company and writes its first-contact items (email, WhatsApp, LinkedIn, image) | [collateral-prep](.claude/skills/collateral-prep/SKILL.md) |
| 4. Approve | An independent review approves A and B+ items; B- items (whose hook cites a negative public source about the company) wait for the owner's "B yes" | [chain-run](.claude/skills/chain-run/SKILL.md) + [scripts/chain](scripts/chain) |
| 5. Send | Queues and sends within the daily cap; LinkedIn and job portals through Chrome; logs every send | [outreach-send](.claude/skills/outreach-send/SKILL.md) + [scripts/outreach-send](scripts/outreach-send) |
| 6. Replies | Records WhatsApp replies, answers each human one after two reviews, posts the exchange to the lane's chat, asks the person who attends about an agreed visit, and asks the owner, on their own phone, what the rules do not cover | [scripts/reply-desk](scripts/reply-desk), [reply-draft](.claude/skills/reply-draft/SKILL.md) |
| 7. Cold calls | Builds the callers' call list from every lane and logs the calls made | [scripts/calls](scripts/calls) |

`chain-run` runs steps 1-4 for a batch and queues the approved items for step 5; `Start-ChainLoop.ps1` repeats it unattended until enough is queued. Each company's progress is one `status` in the lane's `prospects.csv` (found to meeting-held; the full path is in [architecture](docs/architecture.md#workspace-and-lanes)).

## Background jobs

Nothing runs while the PC is off. Windows Task Scheduler, registered by `Register-SendTasks.ps1`:

| Job | When |
|---|---|
| Due sends: sends what is due, restarts a stopped chain loop, checks sends are on track | every 10 minutes, 8:00-20:00 |
| Reply desk | every minute |
| Timeout pings: the hour's send report, and a Telegram alert while a send's result is unknown | hourly, 9:00-24:00 |
| Morning report to the report WhatsApp chat | 8:30 |

Claude app scheduled tasks, set up from [docs/setup.md](docs/setup.md) step 3.10; their instructions are in the skills:

| Task | When | Follows |
|---|---|---|
| `outreach-send-watcher`: checks the day's cap will be met, finds and fixes what stops it | daily, 9:10, 11:10, 13:10, 15:10 and 17:10 | [send-watcher.md](.claude/skills/outreach-send/references/send-watcher.md) |
| `linkedin-send-weekdays`: sends at most one approved LinkedIn item | hourly, weekdays 10:00-17:00 | outreach-send, "Send LinkedIn items" |
| `reply-draft-compare`: second opinion on replies; the desk runs it in the background when one is 90 minutes late | hourly, 8:00-22:00 | reply-draft, "Second opinion" |

## Outside services

WhatsApp through WAHA, a gateway program in Docker (a spare number, not a personal one); the `owner-services` gateway, for asking about a visit from the owner's own number; the sending mailbox (SMTP/IMAP); a Telegram bot for alerts; Claude in Chrome for LinkedIn Sales Navigator and other sites; public datasets and job boards for leads; Python for the chain's pings through `owner-services`.

## Safety

- Nothing is sent unapproved: outreach and replies go by the approval rules in [AGENTS.md](AGENTS.md), and nothing buys without the owner's named yes. To stop, tell the outreach-send skill "stop sending"; a `loop-off` file in `.local/chain-run/` keeps the chain loop off.
- Sends stay within the legal daily cap; send logs and `approvals.csv` are add-only, so the owner can audit everything.
- Each lane has one runner, and only the agent writes its CSVs.
- Never in git: prospect or personal data (PDPA), including research that names them, contracts, fees, bank details, keys or passwords. They live in the workspace or the secrets file; test data is invented.

## Health checks

- Tests and docs audit: [docs/setup.md](docs/setup.md#checking-your-setup-and-your-changes).
- Sending: `scripts/outreach-send/Test-SendSetup.ps1` shows every part `ready`.

## Read next

- [docs/setup.md](docs/setup.md): install and settings.
- [docs/architecture.md](docs/architecture.md): handoffs, scripts, workspace files, status and approval rules.
- [docs/handover-trial.md](docs/handover-trial.md): taking the engine onto another team's devices.
- [STRATEGY.md](STRATEGY.md): why the engine exists.
