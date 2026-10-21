# Setup

For PHP's IT team. Nothing here sends messages, so a first run cannot contact anyone.

## Engine machine (IT)

You need access to this repository and to the business's Drive workspace, Google Drive for desktop (so the workspace is a local path), Claude Code, and Python 3.11+.

1. **Check the workspace's `rules/`.** It must hold approved `business-model.md`, `sales-plan.md` and `messaging.md`. If any is missing or unapproved, stop: the engine does not run for that business until the publisher approves them.
2. **Clone:** `gh repo clone anon0704/php-new-line`.
3. **Set `WORKSPACE_DIR`** in `.claude/settings.local.json` in the clone (it is not committed):

   ```json
   { "env": { "WORKSPACE_DIR": "<local path to the business workspace>" } }
   ```

   The first time a skill opens the workspace, Claude Code asks for access to that folder; allow it.
4. **Install the external skills** the engine invokes, following each publisher's own instructions.

   | Skill | Where to find it |
   |---|---|
   | `sales:account-research` | the `sales` plugin in Anthropic's `knowledge-work-plugins` (github.com/anthropics/knowledge-work-plugins) |
   | compound-engineering plugin (`ce-ideate`, `ce-brainstorm`, `ce-plan`, `ce-work`, `ce-handoff`) | github.com/EveryInc/compound-engineering-plugin |
   | `anthropic-skills:deep-research` | built into Claude Code; confirm it appears in the skill list |
   | `prospecting` | a marketing skill pack; its original publisher is not yet known |

5. **Test run, sends nothing.** Open Claude Code in the clone and ask it to run the `collateral-prep` skill on a test prospect. Compare with a finished pack such as `lanes/job-portals/prospects/greenbay-marine/` in the workspace.

Optional: `python -I scripts/sources/job-portals/pull_mcf.py <data_dir>` then `analyse.py <data_dir>` reproduces the job-ad counts in the workspace's `evidence/job-ad-data/`.

## Sales users

Give the user access to the business's Drive workspace and install Claude Code. They open Claude Code on the workspace folder; its `CLAUDE.md` tells their session how to record approvals and to send setup or configuration requests to IT.
