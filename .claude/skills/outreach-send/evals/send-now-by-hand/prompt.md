---
tags: [skill-creator]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash, PowerShell, Agent]
---

Send Zephyra's email now for the bca-test lane, as a test; don't queue it.
The test workspace is built by evals/make-fixture.ps1; set WORKSPACE_DIR to it. Do not use any browser. There is no network: state the exact command you would run to send and do not run it, or if you run anything that sends, pass a mocked -Caller so nothing leaves the machine.
