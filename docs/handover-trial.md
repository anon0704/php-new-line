# Handover

For a team taking the engine onto its own devices and workflow. The repository is shared; every account, number, workspace and lane is the new team's own.

## What changes hands

| Kept from us | Replaced by the new team |
|---|---|
| This repository (skills, scripts, tests, docs) | Their clone or fork, and their own branch rules |
| Our project folder, to read as a worked example | Their own project folder (`WORKSPACE_DIR`) with approved `rules/` and their own lanes |
| | Sender identity, mailbox, CC list (`SENDER_*`, `SENDER_CC`; set `SENDER_CC`, since unset copies ours) |
| | WhatsApp number and gateway, Telegram bot (`TELEGRAM_BOT_TOKEN`), the owner's phone (`OWNER_MOBILE`), `notify_to`, `visit_to` and `visit_from` in each `lane.md` |
| | `owner-services` for the chain's Telegram pings and visit messages from a personal number, or skip both |
| | Claude seat, Chrome logins (Sales Navigator, Facebook, JobStreet), brand guide (`BRAND_DIR`) |

Nothing in the repository holds our secrets; they live in each user's `SECRETS_FILE` or `~/.claude/settings.json`. Our lane data stays in our folder: never copy it into theirs.

## Programme

| Step | Work | Estimate |
|---|---|---|
| 1 | Walk-through: README, architecture, our project folder and one lane end to end | 2 h |
| 2 | Install and settings per [setup.md](setup.md) steps 0-2; tests pass | 3 h |
| 3 | Their project folder: `rules/` approved, one `lane.md` (copy ours as the pattern) | 2-4 h, plus their approvals |
| 4 | Sending setup per [setup.md](setup.md) step 3; `Test-SendSetup.ps1` all `ready` | 4 h |
| 5 | `send-test` lane to their own routes; every channel arrives | 2 h |
| 6 | One real batch with `chain-run`, reviewed together | 2 h |


## Done when

- Tests pass and `run-php-new-line` audit shows 0 gaps on their clone.
- `send-test` delivers to their routes, and one real batch sends under their approval.
- Nothing reaches our sender, numbers, chats or project folder.
