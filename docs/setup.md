# Setup

How to set up a machine to run the engine. Nothing here sends messages, so a first run cannot contact anyone.

## Setting up a machine

You need access to this repository and to the business's Drive workspace, Google Drive for desktop (so the workspace is a local path), Claude Code, and Python 3.11+.

The workspace is one Drive folder shared with you. Install Google Drive for desktop, then in Google Drive add a shortcut to the shared folder in My Drive so it syncs. Its local path is then `<drive letter>:\My Drive\<folder name>`; the drive letter and folder path differ by machine, and that path is what step 3 records.

1. **Check the workspace's `rules/`.** It must hold approved `business-model.md`, `sales-plan.md` and `messaging.md`. If any is missing or unapproved, stop: the engine does not run for that business until Letitia approves them.
2. **Clone:** `gh repo clone anon0704/php-new-line`.
3. **Set `WORKSPACE_DIR`** in `.claude/settings.local.json` in the clone (it is not committed):

   ```json
   {
     "env": { "WORKSPACE_DIR": "<local path to the business workspace>" },
     "permissions": { "additionalDirectories": ["<local path to the business workspace>"] }
   }
   ```

4. **Install the external skills** the engine invokes, following each publisher's own instructions.

   | Skill | Where to find it |
   |---|---|
   | `sales:account-research` | the `sales` plugin in Anthropic's `knowledge-work-plugins` (github.com/anthropics/knowledge-work-plugins) |
   | compound-engineering plugin (`ce-ideate`, `ce-brainstorm`, `ce-plan`, `ce-work`, `ce-handoff`) | github.com/EveryInc/compound-engineering-plugin |
   | `anthropic-skills:deep-research` | built into Claude Code; confirm it appears in the skill list |
   | `prospecting` | a marketing skill pack; its original publisher is not yet known |

5. **Test run, sends nothing.** Open Claude Code in the clone and ask it to run the `collateral-prep` skill on a test prospect. Compare with a finished pack in the workspace's `lanes/job-portals/prospects/`. Every engine run starts here, in the clone; a session opened on the workspace cannot load the engine skills or `WORKSPACE_DIR`.

Optional: `python -I scripts/sources/job-portals/pull_mcf.py <data_dir>` then `analyse.py <data_dir>` reproduces the job-ad counts in the workspace's `evidence/job-ad-data/`.

## Reviewing and approving from the workspace

Anyone with access to the workspace can open Claude Code on it to read prospect files, correct facts and record approvals; its `CLAUDE.md` says how. Engine runs start in the repo (step 5).
