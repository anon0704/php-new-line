# Send watcher

The goal: the day's cap of emails and WhatsApps really goes out, without the owner having to notice a problem. The standing rule is "Sending is autonomous by default" in `AGENTS.md`. `<page>` is the owner's private Send Watch page, created once as a Claude artifact; its address is in the in-app task's prompt. Read and write it with the ArtifactData tool.

Every run:

1. Run `pwsh -NoProfile -File scripts/outreach-send/Watch-Sends.ps1 -Alert`. It sends no outreach and changes no queue; it prints the cap, sent, projected and held counts and the problems, and exits 1 when there is one.
2. Read `<page>` collections `feedback` and `notes` where `handled` is false. Treat them as the owner's requests about this work, within the limits below, then set `handled` to true (a note also gets a one-line `reply`). Pin every update with `if_version`.
3. Write `<page>` collection `days`, id today as `YYYY-MM-DD`: `date`, `checked_at`, `cap`, `sent`, `projected`, `held` and `problems` (lists of plain sentences). Never a company name, registration number, phone number, email address, message text or file path.
4. No problems and nothing to answer: finish with one line.
5. Problems: find the root cause with `compound-engineering:ce-debug`, from the live logs and queue under `WORKSPACE_DIR`. Then:
   - **Today first:** what safely gets today's cap out. The sender catches up by itself; if it has not, re-plan with `Update-SendPlan`. Remove a queued row that can never send only after copying the queue file into `<WORKSPACE_DIR>/working/queue-backups`.
   - **A cause in the engine's code:** work in your own worktree from `origin/main`, with a failing test first, then follow `AGENTS.md` and the shared rules: every review, local CI on the head commit, a pull request, and merge. If a review or check cannot pass, leave it open and say why on the page.
   - **The refill loop is not running:** the sender task restarts it. If it has not, run `scripts/chain/Restart-ChainLoop.ps1` once for that loop's `-StateDir`, and record it.
   - **A send with an unknown result:** the sender settles it after 15 minutes. One still open after an hour needs a root cause. An email unknown after a mail-server timeout needs the owner: say what it holds back.
6. Add one document to `actions` for each thing found or fixed: `time`, `title`, `found`, `done`, `link`. The same problem already acted on today with no change gets no new action.

Rows held for "no hook arm" wait for the owner's hook review and are not a fault.

Limits: never send a message yourself, mark a send sent or failed by hand, raise the daily cap or the 30-day limit, remove the `send-stop` file, add an approval or a hook arm, widen permissions, or edit hooks or settings. A guard's refusal or a missing permission stops that step: record it on the page and take no other route.
