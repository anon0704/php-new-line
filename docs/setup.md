# Setup

How to set up a machine to run the engine. Nothing in setup sends to a prospect.

**What the owner provides before you start** (none of it is in this repository; ask for each, never invent one):

| Item | Used for |
|---|---|
| Access to the business's project folder (give only the folders you need; it holds prospect data) | `WORKSPACE_DIR` |
| A Claude Code subscription seat | running the skills |
| A spare WhatsApp number and the phone to scan its QR code (not a personal number) | sending WhatsApps |
| The sending mailbox's server, login and password | sending emails and saving drafts |
| A Telegram account for the ping bot | send alerts |
| Access to the `owner-services` repository, cloned beside this one | the chain's Telegram pings, and asking about a visit from a personal number (not needed for a trial) |
| A LinkedIn account with Sales Navigator, signed in to Chrome | finding people and LinkedIn sends |
| Facebook and JobStreet logins in Chrome | contact discovery and job-portal items |

Before you start, you have this repository cloned, a copy of the business's project folder (kept wherever you like), Claude Code, git and PowerShell 7 (`pwsh`). The chain's pings also need Python, to run `owner-services`.

0. **Check the project folder's `rules/`.** It must hold approved `business-model.md`, `sales-plan.md` and `messaging.md`. A business without them first completes the business-planning stages in the "Workflow for future sessions" table of its `rules/business-model.md`.
1. **Add these settings to your user settings file, `~/.claude/settings.json`** (merge them into what is already there). Every Claude Code session on the machine reads that file. Do not use the clone's `.claude/settings.local.json`: it is not committed, so each session's own working copy (worktree) starts without it, and it is lost when that copy is cleaned up. These values apply to every project on this machine, including the sender's contact details and read access to both folders, so keep to the one business you run from this machine.

   ```json
   {
     "env": {
       "WORKSPACE_DIR": "<path to the project folder>",
       "BRAND_DIR": "<path to the folder holding the brand guide>",
       "SENDER_NAME": "<full name>",
       "SENDER_TITLE": "<title and business>",
       "SENDER_EMAIL": "<email address>",
       "SENDER_MOBILE": "<mobile number>"
     },
     "permissions": {
       "additionalDirectories": ["<WORKSPACE_DIR path>", "<BRAND_DIR path>"]
     }
   }
   ```

   - `WORKSPACE_DIR`: the business's project folder.
   - `BRAND_DIR`: the folder holding the business's brand guide.
   - `SENDER_*`: the person who signs outreach from this machine.
   - `SENDER_CC` (optional): comma-separated addresses copied on every email sent; unset means `eio@php-cpa.com.sg`.
   - `additionalDirectories`: lets Claude Code read both folders.
   - `Set-SendSettings.ps1` (step 3.6) always writes what it asks for, secrets included, into this `env` block. A setting is read from the environment, then the `php-new-line` section of the shared secrets file at `SECRETS_FILE`, then this `env` block.

2. **Install the external skills** the engine invokes, following each publisher's instructions.

   | Skill | Where to find it |
   |---|---|
   | `sales:account-research` | the `sales` plugin in Anthropic's `knowledge-work-plugins` (github.com/anthropics/knowledge-work-plugins) |
   | compound-engineering plugin (`ce-ideate`, `ce-brainstorm`, `ce-plan`, `ce-work`, `ce-handoff`) | github.com/EveryInc/compound-engineering-plugin |
   | `anthropic-skills:deep-research` | built into Claude Code; confirm it appears in the skill list |

3. **Set up sending (component 4)**, only on the machine that sends. Each user sets up their own accounts; keys never go in the repository.
   Run each command below in PowerShell 7 (`pwsh`; install it from Microsoft if `pwsh` is not found), from the repository clone.
   1. **Docker:** install Docker Desktop (docker.com) with WSL2 when it asks, restart if told to, and start Docker Desktop.
   2. **WhatsApp gateway (WAHA, free):** if this PC already runs a WAHA gateway, use it and skip to the next step. Otherwise choose an API key and a dashboard password, then run:
      `docker run -d --name waha -p 127.0.0.1:3002:3000 -e WAHA_API_KEY=<your key> -e WAHA_DASHBOARD_USERNAME=admin -e WAHA_DASHBOARD_PASSWORD=<your password> --restart unless-stopped devlikeapro/waha`
   3. **Sending number:** open the dashboard (`http://127.0.0.1:3002/dashboard`, or your existing gateway's), sign in, enter the API key if asked, start a new session for the sending number (note its name), and scan the QR code with the sending phone (WhatsApp, Linked devices). Use a spare number, not a personal one.
   4. **Telegram pings:** in Telegram, message @BotFather, send `/newbot` and copy the token. Send your new bot any message, open `https://api.telegram.org/bot<token>/getUpdates` in a browser and copy the number after `"chat":{"id":`.
   5. **LinkedIn, Facebook and JobStreet:** install the Claude in Chrome extension and sign in to LinkedIn (with Sales Navigator), Facebook and JobStreet in that same Chrome.
   6. **Enter the settings:** run `pwsh -File scripts/outreach-send/Set-SendSettings.ps1` and answer each question (mail server, port, login and password from the email provider, plus the IMAP server and Sent folder if they differ from the sending server and `Sent Items`, so each email's copy lands in Sent; WAHA address `http://127.0.0.1:3002`, key and session name; your own mobile number, `OWNER_MOBILE`, which gets replies that need you and copies of visit messages, and the 8:30 morning report unless you give a WhatsApp group id (ending `@g.us`) or another mobile as `REPORT_TO`, sent from the sending number; Telegram token and chat id). Restart Claude Code afterwards.
   7. **Each lane:** its `lane.md` needs a `reply_owner: <name>` line (without it nothing is sent and no reply is read), `send_schedule: now` to send each email and WhatsApp as soon as it is ready (default `random`), `notify: hourly|daily|both|off` for how you hear about sends (default `daily`: the 8:30 morning report; `hourly`: one WhatsApp an hour listing each send; `both`; `off`), `notify_to: <group id>@g.us` or a mobile for the chat that gets the hourly report, each answered reply and any fault (default: your number), `visit_to: <mobile> <name>` for who attends visits and `visit_from: <owner-services WhatsApp account>` to ask them from that number (default: the sending number; with no `visit_to`, you are asked to forward it), `visit_calendar: <email>` for the calendar an agreed visit goes in once you say ok, `portal_submit: no` to stop job-portal applications at the final review page unsubmitted (default `yes`), `chrome_browser: <name>` to pick the Claude in Chrome browser (default: the connected one), and `linkedin_notes_per_month: <n>` and `linkedin_notes_day: <1-28>` lines when the LinkedIn account limits personalised invitations (3 on a free account).
   8. Set this PC's clock to Singapore time (Settings, Time & language).
   9. From the main clone, never a worktree, run `pwsh -File scripts/outreach-send/Register-SendTasks.ps1` once (the four Windows tasks in the README's "Background jobs").
   10. In the Claude desktop app, opened on this clone, create the three scheduled tasks in the README's "Background jobs", at the times given there. Each prompt is one line: "In <clone path>, run the <skill> skill: <the section or file it follows>. Do nothing else." Add the Send Watch page's address to the watcher's, and to LinkedIn's "for every lane; never ask the owner; one Chrome tab, closed at the end". Run each once and choose Always allow when it asks. Then run `pwsh -File scripts/outreach-send/Test-SendSetup.ps1`: every line should say `ready`, otherwise it says what is missing.

## Checking your setup and your changes

- **Tests** (a few minutes; invented data, nothing is sent): `$failed = 0; Get-ChildItem tests/*.tests.ps1 | ForEach-Object { pwsh -NoProfile -File $_.FullName | Select-Object -Last 1; if ($LASTEXITCODE) { $failed++ } }; if ($failed) { throw "$failed test file(s) failed" }`. Each script prints `All checks passed.` and exits 1 if a check fails.
- **Machine readiness:** `pwsh -File scripts/outreach-send/Test-SendSetup.ps1` (sends nothing to a prospect).
- **The gate before every push** is the local CI, `Invoke-LocalCI.ps1` in the governance repository (see the shared rules). There is no GitHub CI gate; `.github/workflows/ci.yml` is the governance template; its tests job is a placeholder.
- **First send test:** create the invented `send-test` lane with `scripts/outreach-send/New-SendTestLane.ps1` (your own routes as `-Email`, `-Mobile`, `-LinkedIn` and `-PortalUrl`, plus the mandatory `-ReplyOwner`), ask Claude to run the chain for lane `send-test` with a batch of 1, and confirm each channel arrives at your own routes before any real prospect.

## Using the engine

Start every engine session by opening Claude Code in the repository clone; it reads the project folder through the settings above. Anyone may also open Claude Code on the project folder to read files, correct facts and record approvals; the folder's `CLAUDE.md` says how.

To keep sends supplied, run `pwsh -File scripts/chain/Start-ChainLoop.ps1 -Lanes <lane>` from the main clone with the Claude CLI signed in. It runs fresh headless chain runs, one prospect each, least-stocked lane first, until each has `-QueueTarget` (135, 5 days of 27) queued, rests until 07:00 Singapore time, and pings the owner on Telegram (`owner-services`) when it rests or stops. Once started, the sender task restarts it if it dies; a `loop-off` file in `.local/chain-run/` keeps it off. The next run resumes from each prospect's status.

The prospect engine (component 3) keeps a small cache of live ACRA companies on each machine, in `%LOCALAPPDATA%/prospect-engine/`, outside git and the project folder. The prospect-engine skill builds and refreshes it; nothing needs setting up by hand.

The call list is `call-tracker.csv` in the project folder. With several callers, list their names one per line in `callers.txt` there: each gets `call-sheet-<name>.csv`, their rows stay theirs, new rows go to whoever has fewest open, and `call-tracker.csv` becomes a read-only overview. Work top down (call-backs, then not yet called). Record each call (an outcome code: no-answer, voicemail, gatekeeper, spoke, callback, meeting, not-interested, wrong-number or dnc; a note; a call-back date), save, close the sheet, then run `pwsh -File scripts/calls/Update-CallTracker.ps1`. Each chain run also runs it. To log the same code twice, clear `logged`.
