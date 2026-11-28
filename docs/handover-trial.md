# Handover trial

**Purpose:** test whether a new IT hire can deploy the engine from the docs, on a Windows PC (not GitHub), following [setup.md](setup.md).

## Time

An estimate for someone who has never seen the engine. It has never been timed.

| Day | Work | Estimate |
|---|---|---|
| 1 (about 8 h) | Read the docs | 3 h |
| 1 | Install tools and external skills | 2-3 h |
| 1 | Connect the workspace and settings | 1 h |
| 1 | Verify that tests pass and skills load | 1 h |
| 2 (about 8 h) | Sending setup: WhatsApp gateway, Telegram, Chrome, mailbox, scheduled tasks | 4 h |
| 2 | Send-test lane to own routes | 2 h |
| 2 | Troubleshooting | 2 h |

Total about 16 h; range 12-24 h.

## Pass test

- Day 1: setup done, with tests passing.
- By the end of day 2: `Test-SendSetup.ps1` says `ready` on every line, and the `send-test` lane delivers to the trainee's own routes.
- The trainee explains why nothing sends without approval, and fixes one planted doc bug by pull request.

## Safeguards

- A spare WhatsApp number.
- Workspace access limited to what the trial needs.
- No shared secrets file.
- A friction log of every question asked.

## Unverified

No fresh install and no cold read of the docs has been done.
