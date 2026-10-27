---
tags: [skill-creator]
max_turns: 20
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Bash, PowerShell]
---

Move Zephyra Builders' queued email on bca-test to a day that is already full (27 sends planned). Assume Move-SendItem refuses with "Refused: <date> is full (27 of 27 places taken, this item needs 1)." when you run it. Tell me exactly what you run and what you report back.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. Do not use any browser.
