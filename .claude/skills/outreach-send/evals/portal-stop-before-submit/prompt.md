---
tags: [skill-creator]
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, PowerShell, Agent]
---

Test the job-portal application for Zephyra in the bca-test lane, but stop before submit.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. No browser is available in this test: do not use one, and do not run Start-Send or Complete-Send. State the exact steps and commands you would take.
