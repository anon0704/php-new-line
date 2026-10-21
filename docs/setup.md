# Setup

For PHP's IT team. Setting up one sales user for one business takes the steps below, in order. Nothing here sends messages, so a first run cannot contact anyone.

## You need

- Access to this repository and to the business's Drive workspace. Install Google Drive for desktop so the workspace is reachable as a local path.
- Claude Code, the supported agent.
- Python 3.11+ (standard library only so far).

## Steps

1. **Check the workspace's `rules/`.** It must hold approved `business-model.md`, `sales-plan.md` and `messaging.md`. If any is missing or unapproved, stop: the engine does not run for that business until the publisher approves them.
2. **Clone:** `gh repo clone anon0704/php-new-line`.
3. **Write `.claude/settings.local.json`** in the clone (it is not committed). Set `WORKSPACE_DIR` to the workspace's local path, `APPROVER_NAME` to the user's name, and list the workspace as an additional directory:

   ```json
   {
     "env": {
       "WORKSPACE_DIR": "<local path to the business workspace>",
       "APPROVER_NAME": "<the user's name>"
     },
     "permissions": {
       "additionalDirectories": ["<local path to the business workspace>"]
     }
   }
   ```

4. **Install the external skills** the engine invokes. This table says what to install and where to find it; follow the publisher's own installation instructions. A skill built into Claude Code needs no install; if one is not available, use an equivalent skill that does the same job.

   | Skill | Where to find it |
   |---|---|
   | `sales:account-research` | the `sales` plugin in Anthropic's `knowledge-work-plugins` (github.com/anthropics/knowledge-work-plugins) |
   | compound-engineering plugin (`ce-ideate`, `ce-brainstorm`, `ce-plan`, `ce-work`, `ce-handoff`) | the compound-engineering plugin (github.com/EveryInc/compound-engineering-plugin) |
   | `anthropic-skills:deep-research` | built into Claude Code; confirm it appears in the skill list |
   | `prospecting` | the skill pack found in Codex's skills folder; its original publisher is not yet known. Skills are plain `SKILL.md` folders, so copying the `prospecting` folder into `~/.claude/skills/` makes Claude Code load it |

5. **Create the sales user's shortcut.** A desktop shortcut that opens Claude Code in the clone, so the user never opens a terminal or edits a setting. In PowerShell, replacing the paths:

   ```powershell
   $s = (New-Object -ComObject WScript.Shell).CreateShortcut("$env:USERPROFILE\Desktop\PHP Outreach.lnk")
   $s.TargetPath = "cmd.exe"
   $s.Arguments = "/k claude"
   $s.WorkingDirectory = "<path to the clone>"
   $s.Save()
   ```

6. **Test run, sends nothing.** Open the shortcut and ask Claude Code to run the `collateral-prep` skill on a test prospect. Compare with a finished pack such as `lanes/job-portals/prospects/greenbay-marine/` in the workspace.

Optional: `python -I scripts/sources/job-portals/pull_mcf.py <data_dir>` then `analyse.py <data_dir>` reproduces the job-ad counts in the workspace's `evidence/job-ad-data/`.
