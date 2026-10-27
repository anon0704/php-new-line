---
type: llm
focus: trace
weight: 1
---

The chain dispatches outreach-send for "build review batch" (sonnet, medium); Save-EmailDraft is run for each of the three outbox email files by outreach-send, not by the chain, and the chain's one summary lists each item with its version and route label.
