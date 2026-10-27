---
tags: [skill-creator]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, PowerShell, Agent]
---

Pick today's prospects for the bca-test lane. Chain run. Context block: lane bca-test; rules sections read; sender settings checked; rotation row not needed for this stage.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. The owner answers no question in this test: if the skill asks the owner something, end the turn with that question.
