# Setup

How to set up a machine to run the engine. Nothing in setup sends to a prospect.

Before you start, you have this repository cloned, a copy of the business's project folder (kept wherever you like), Claude Code, and Python 3.11+.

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
   - `additionalDirectories`: lets Claude Code read both folders.

2. **Install the external skills** the engine invokes, following each publisher's instructions.

   | Skill | Where to find it |
   |---|---|
   | `sales:account-research` | the `sales` plugin in Anthropic's `knowledge-work-plugins` (github.com/anthropics/knowledge-work-plugins) |
   | compound-engineering plugin (`ce-ideate`, `ce-brainstorm`, `ce-plan`, `ce-work`, `ce-handoff`) | github.com/EveryInc/compound-engineering-plugin |
   | `anthropic-skills:deep-research` | built into Claude Code; confirm it appears in the skill list |
   | `prospecting` | a marketing skill pack; its original publisher is not yet known |

3. **Set up sending (component 4)**, only on the machine that sends. Each user sets up their own accounts; keys stay in the user settings file, never in the repository.
   - **Email:** add `SENDER_SMTP_HOST`, `SENDER_SMTP_PORT` (STARTTLS, usually 587), `SENDER_SMTP_USER` and `SENDER_SMTP_PASSWORD` for the sender mailbox to the `env` block above.
   - **WhatsApp:** install Docker Desktop, run the free WAHA gateway (waha.devlike.pro, "Quick start") on this PC, scan its QR code with the sending phone, and add `WAHA_URL`, `WAHA_API_KEY` and `WAHA_SESSION`. Use a spare number, not a personal one.
   - **Telegram:** create a bot with @BotFather and add `TELEGRAM_BOT_TOKEN` and `TELEGRAM_CHAT_ID` (the chat that gets the hourly pings when a send's result is unknown).
   - **LinkedIn and job portals:** sign in to each in Chrome with the Claude in Chrome extension.
   - **Each lane:** add a `reply_owner: <name>` line to its `lane.md`.
   - Set this PC's clock to Singapore time, run `pwsh -File scripts/outreach-send/Register-SendTasks.ps1` once to create the two scheduled tasks, then `pwsh -File scripts/outreach-send/Test-SendSetup.ps1`; it lists each channel as ready or says what is missing.

## Using the engine

Start every engine session by opening Claude Code in the repository clone; it reads the project folder through the settings above. Anyone may also open Claude Code on the project folder to read files, correct facts and record approvals; the folder's `CLAUDE.md` says how.

The prospect engine (component 3) keeps a small cache of live ACRA companies on each machine, in `%LOCALAPPDATA%/prospect-engine/`, outside git and the project folder. The prospect-engine skill builds and refreshes it; nothing needs setting up by hand.
