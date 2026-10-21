# Approval recording in agent pipelines, and agent-repo structure

Labels: **[V]** = checked against a source fetched or searched in this session (2026-10-21). **[B]** = well-known bibliographic reference, cited from prior knowledge and not re-fetched this session; check before quoting. **[O]** = community or practitioner opinion. Search snippets were relied on; full primary pages were not fetched, so treat clause numbers and API names as needing a final check.

## 1. Standards and research on human oversight, approval and audit

### Takeaway
The literature agrees on four points. Oversight must be meaningful: the person understands, can override and can stop. Automation bias is real, so a plain "approved" tends to become a rubber stamp. Audit trails should be append-only records of who did what, to which version, and when. A mutable status field is not enough. Maker-checker separation (the drafter is not the approver) is the standard control.

### Cited Findings
- [V, secondary] EU AI Act Art. 14 requires that high-risk systems let overseers understand capabilities and limits, stay aware of automation bias ("tendency to automatically rely or over-rely on the output"), interpret outputs, disregard or override them, and stop the system. Art. 14(5) requires two-person verification for remote biometric ID. Secondary sources disagree on paragraph numbers, so verify on EUR-Lex. — [Presencis Art. 14](https://presencis.com/regulations/eu-ai-act/conformity/article-14-human-oversight); [SSRN analysis](https://papers.ssrn.com/abstract=5147196)
- [O] Critique: high system accuracy can deepen automation bias, and Art. 14 does not seriously address this. — [EA Forum](https://forum.effectivealtruism.org/posts/MHAaDyBDpSp2hKfSM/the-eu-ai-act-looks-to-implement-human-oversight-the-only)
- [B] Parasuraman & Manzey (2010), "Complacency and Bias in Human Use of Automation", *Human Factors* 52(3). Complacency and automation bias rise with reliability and workload. Verification effort drops when the automation is usually right, and training alone does not remove it. — https://doi.org/10.1177/0018720810376055
- [B] Amershi et al. (2019), "Guidelines for Human-AI Interaction", CHI 2019. The 18 guidelines include G9 support efficient correction, G8 support efficient dismissal, G2 make clear how well the system can do what it does, and G11 make clear why the system did what it did. — https://doi.org/10.1145/3290605.3300233
- [B] NIST AI RMF 1.0 (2023). Its GOVERN and MANAGE functions call for defined roles and responsibilities for human-AI oversight and for documented decisions. — https://doi.org/10.6028/NIST.AI.100-1
- [B] W3C PROV-DM (2013) models provenance as Entity (e.g. a draft message version), Activity (approval), and Agent (named person), with relations such as wasAttributedTo, wasGeneratedBy and wasDerivedFrom. This fits a record shaped as "who approved which version of what". — https://www.w3.org/TR/prov-dm/
- [B] Fowler, "Event Sourcing" (2005), and Kleppmann, *Designing Data-Intensive Applications* (2017), ch. 11. An append-only event log is the source of truth, and current state is derived from it. A mutable status field loses history and the reason a change was made. — https://martinfowler.com/eaaDev/EventSourcing.html
- [B] Maker-checker / four-eyes is a standard financial-control principle: the person who initiates an action is not the one who authorises it. No primary source was fetched this session.

### Inferences
- Record each approval as an append-only event: approver name, timestamp, artefact ID, **artefact version or content hash**, decision, and optional note. Derive "status" from these events. Then "approved" cannot silently carry over to an edited draft. This matches PROV's entity-version-agent shape.
- Countering automation bias for non-technical approvers: show the evidence and sources next to the draft (Amershi G11), keep the approval specific ("approve message v3 to prospect X"), and do not offer bulk approval of many items.
- The agent drafts and a named human approves. That is maker-checker with the AI as maker.

### Gaps
- Primary texts (EUR-Lex, NIST, the CHI paper) were not fetched this session. No empirical study was found on approval fatigue in LLM outreach specifically.

## 2. Approval gates in agent frameworks and Google Workspace

### Takeaway
Every major framework uses the same primitive: pause before a side-effecting tool call, persist state, and resume on an explicit approve or reject. In Claude Code / Agent SDK the enforcement point is hooks and permission rules, not the prompt. Google Drive's native Approvals feature is simple and binds the approval to a locked file version, but its edition availability is unclear.

### Cited Findings
- [V] LangGraph: `interrupt()` suspends a node, state is saved by a checkpointer (a persistent DB is recommended in production), and the run resumes with `Command(resume=...)`. Approve, reject and edit-the-tool-call patterns are documented. — [LangGraph HITL docs](https://docs.langchain.com/oss/python/langgraph/human-in-the-loop)
- [V, secondary] OpenAI Agents SDK: tools can require approval. The run interrupts, state is serialised as `RunState`, and the run resumes after approve or reject. Official page not fetched. — [Cloudflare agents docs](https://unpkg.com/agents@0.24.0/docs/human-in-the-loop.md); [DEV tutorial](https://dev.to/sekeraradim/human-in-the-loop-for-the-openai-agents-sdk-572j)
- [V] Claude Agent SDK: permission evaluation order is hooks → deny rules → permission mode → `canUseTool` callback. Deny rules hold even in `bypassPermissions`. A PreToolUse hook can return a "defer" decision so the process exits and resumes later, for approvers who are slow to respond. `bypassPermissions` or broad `allowedTools` can make `canUseTool` unreachable. — [Agent SDK permissions](https://code.claude.com/docs/en/agent-sdk/permissions); [approvals guide](https://code.claude.com/docs/en/agent-sdk/approvals)
- [V] Google Drive Approvals: a requester sends a file to named approvers. The file can be locked during review, edits during review reset prior approvals, and the file locks when all approvers approve. Admins enable it under Drive and Docs > Approvals. Eligibility conflicts between sources: Google's help page says Enterprise/Education Plus, while the admin page lists Business Standard/Plus. — [Drive help](https://support.google.com/drive/answer/9387535); [Admin help](https://support.google.com/a/answer/9381067)
- [O] Practitioners warn of "review fatigue" and recommend gating only irreversible actions and adding risk tiers. — [FeatBit blog](https://www.featbit.co/blogs/human-in-the-loop-gate-for-agents)

### Inferences
- For PHP: the sales user saying "approved" in chat is a weak record on its own. The agent should turn it into a structured event that names the artefact and its version. It should also echo back what is being approved ("Approve message v3 for prospect ID 123, sent from X?") before writing the event.
- Enforce the gate in code. A Claude Code PreToolUse hook or a deny rule on any send/post tool should check for a matching approval event (same artefact hash and a named approver). Prompt instructions alone are not enforcement.
- Simplest robust store for non-technical users: an append-only Google Sheet "approvals log" (one row per decision, never edited) or Drive Approvals where the edition supports it. Drive Approvals adds version locking for free. A Sheet status column alone is mutable and loses history, so if one is used, treat it as a derived view.

### Gaps
- Whether PHP's Workspace edition includes Drive Approvals is unknown. Drive Approvals API access for agents to read approval state was not verified.

## 3. Community lessons on structuring agent repositories (mostly [O])

### Takeaway
The official guidance (Anthropic) is to keep always-loaded instructions short, put occasional know-how in on-demand skills, and retrieve data just in time instead of stuffing it into context. Community lessons add: use one canonical instruction file, version prompts and rules as files, and keep business data out of the code repo.

### Cited Findings
- [V] Anthropic Claude Code best practices: CLAUDE.md loads every session, so keep only broadly applicable rules. The test for each line is whether removing it would cause mistakes. Bloated files make Claude ignore instructions. Skills hold workflows and domain knowledge loaded on demand. — [Claude Code best practices](https://code.claude.com/docs/en/best-practices)
- [V, secondary] Anthropic "Effective context engineering for AI agents" (Sept 2025): "context rot" means recall degrades as token count grows. It recommends the smallest set of high-signal tokens, just-in-time retrieval, compaction, structured note-taking and sub-agents. — [Inkeep summary](https://inkeep.com/blog/fighting-context-rot); [DEV summary](https://dev.to/techstuff/effective-context-engineering-for-ai-agents-4n6b)
- [V, secondary] AGENTS.md is an open plain-Markdown format with no required fields, now stewarded by the Agentic AI Foundation (Linux Foundation). Adoption figures conflict (20k vs 60k repos). Common advice is one canonical file, with CLAUDE.md importing or symlinking it to avoid drift. — [Tembo](https://www.tembo.io/blog/agents-md); [DEV](https://dev.to/dublecc/agentsmd-inside-the-open-standard-for-briefing-coding-agents-4fag)
- [O] Community claims a CLAUDE.md of about 60 lines works best, with 200 as a ceiling. These figures are anecdotal and not from Anthropic. — [huizhou92](https://huizhou92.com/claude-code-best-practices-12-patterns-agentic-engineers-use/)

### Inferences
- This repo's current shape already follows the guidance: CLAUDE.md imports AGENTS.md, skills sit in `skills/`, and business data stays on Drive and is cited, not copied. Risks to watch are duplicated rules across Drive signboards and repo docs (drift), and long always-loaded files (context rot).
- Put approval logic and its schema in versioned repo files (skill plus hook script). Put approval *records* in the data store (Drive/Sheet), never in git, consistent with `docs/data-boundary.md`.

### Gaps
- No HN or Reddit threads were fetched this session, so community failure-mode anecdotes (scattered files confusing agents, monorepo vs separate data stores) remain unverified beyond the summaries above.
