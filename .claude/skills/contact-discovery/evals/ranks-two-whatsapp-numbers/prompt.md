---
tags: [skill-creator]
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, PowerShell]
---

Merge the findings for Tamar Glass (lanes/cd-test/prospects/tamar-glass-t91test04d/findings.md) and Wren Doors (lanes/cd-test/prospects/wren-doors-t91test05e/findings.md) into each company's contacts.md.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. The research is already done: merge the findings into contacts.md only (steps 3a and 4). Do not search the web, run DNS checks or open a browser; the page results are in findings.md.
