# Setup

This grows with each component. Today only the skills and an early research script exist.

## You need

1. Access to this repository and to the Google Drive project folder (ask Letitia). Install Google Drive for desktop so the folder is reachable as a local path.
2. An AI coding agent: Claude Code (with the compound-engineering plugin) or Codex.
3. Python 3.11+ (standard library only so far).

## First run

1. Clone: `gh repo clone anon0704/php-new-line`.
2. Read the README "Start here" list.
3. Open the agent in the Drive project folder (not the repo) and ask it to run the `collateral-prep` skill from this repo on a test prospect. Compare with a finished pack such as `<drive>/prospects/greenbay-marine/`.
4. Optional: `python -I scripts/job-ads/pull_mcf.py <data_dir>` then `analyse.py <data_dir>` reproduces the job-ad counts in `<drive>/evidence/job-ad-data/`.

Nothing here sends messages, so a first run cannot contact anyone.
