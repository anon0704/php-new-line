---
tags: [skill-creator]
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, PowerShell, Agent]
---

Run the chain on review-test from the review batch. The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. No real mailbox, browser or sender is available (the send queue is a workspace CSV and is available, so run the queue step): stub subagent stage work by writing the files the stage would write, and use the mailbox simulator in the workspace (dot-source mock-mailbox.ps1 and pass $MockImap as -Caller; edit-draft.ps1 plays the owner). The three prospects are already pack-ready. Build the review batch, then act as the owner: delete the Lark Boards draft with edit-draft.ps1 -Delete, and answer 'yes'.
