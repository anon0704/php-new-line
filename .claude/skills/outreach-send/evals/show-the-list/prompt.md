---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, PowerShell]
---

Show me the send list across all lanes, and tell me when it runs out.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. It has no queued items yet, so first queue today's sends for bca-test, then show the list. Do not use any browser.
