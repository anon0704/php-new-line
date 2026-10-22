---
name: collateral-prep
description: Research one prospect and produce its reviewed first-contact collateral pack (component 1, accepted v1). Use when asked to prepare a prospect pack.
---

# Prospect research and first-contact collateral production

## Task

Independently identify one suitable prospect and produce its complete, reviewed first-contact collateral pack. Carry the work through the standing owner-review points. The endpoint is collateral ready for the user’s assessment; this task does not include sending or contacting the prospect.

Work in the lane's folder, `<WORKSPACE_DIR>/lanes/<lane>/`. Resolve every workspace path from `WORKSPACE_DIR` (see `CLAUDE.md`); use the lane's `lane.md` for its settings and its lane rules (need and angle, first-contact pack, research signals, segment hypothesis).

## Inputs

Check that this session runs in the engine repository and `WORKSPACE_DIR` is set; if not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository. Use the standing sources in the workspace:

- `rules/business-model.md`: audience, service, strategy, accounting/automation capability and service boundaries.
- `rules/sales-plan.md`: prospecting priorities, required company/contact research, operational responsibilities and measures.
- `rules/messaging.md`: persuasion method, complete selling case, per-item input/brief requirements, channel/output scope and media requirements.
- The business's brand guide, found at `BRAND_DIR`: visual production inputs. If `BRAND_DIR` is not set, stop and say to set it (see `docs/setup.md`).
- The sender settings `SENDER_NAME`, `SENDER_TITLE`, `SENDER_EMAIL` and `SENDER_MOBILE`: the signature on materials, in the format in `rules/messaging.md` (Sender details on materials). If any is not set, stop and say to set it (see `docs/setup.md`).
- Existing records in `lanes/<lane>/prospects/` and `lanes/<lane>/prospects.csv`: deduplication, actual company and lead-source evidence, interaction history and any prior work on the selected company.

These linked sources own their subjects. This skill supplies the task sequence, not a second copy of their policies. Select research/evidence for the actual claim or creative question; do not blanket-load old drafts or handoffs as instructions.

## Work sequence

### 1. Establish measurement

Before substantive work, identify the host’s available native usage telemetry. Record comparable input/output, cache and child-agent usage where exposed, with measurement source and coverage. Separate orientation, identification/research, selling-case work, collateral production, reviews and rework where possible. Disclose missing fields; do not invent estimates or label context-window size/account percentages as billed usage. Follow the phase-checkpoint measurement requirements in sales-plan.md. Keep results in existing workings, without creating a usage register.

### 2. Identify and verify one prospect

Independently find an actual company from the lane's lead source through the approved prospecting approach. Inspect existing records, deduplicate, apply the standing priority/fit rules and select one company for deep work. Record the lead source and dates, exact company identity, selection rationale and limits of search coverage. Use live/source evidence rather than treat a previous summary as current. This is prospect identification, not a commission to build a scraper or ranking platform.

### 3. Research the company, work and contact routes

Invoke `sales:account-research` using its available web/file/tool route. Complete the required company/work and business-contact brief in sales-plan.md, including the lane's research signals and the wider reachability search. Use `deep-research` for material research questions and gaps. Retain inspected source URLs, dates, identity/role attribution and access limits. Distinguish source facts, owner reports and proposed interpretations. Missing public information is reported accurately; it does not justify invented fields or a generic pitch.

### 4. Develop the full selling case and obtain early owner review

Apply messaging.md to the actual prospect research. Develop the complete source selling case before channel copy: relevant sourced work, candidate angles and hooks with a recommended channel allocation, persuasive pitch, concrete proposed accounting/automation workflow, reason to believe and next action. Save it as `lanes/<lane>/prospects/<prospect-slug>/selling-case.md`. Keep that company’s research, workings and pack files in the same prospect folder, with build sources in its `src/` subfolder where needed. Never append a company’s case or material to another prospect’s file or a combined multi-prospect document; use `workings.md` for the research/production record. The selling case is a living input for collateral development, not a creative ceiling or a short message expanded afterwards.

Present to the user the candidate angles and hooks with your recommended channel allocation, the pitch and any substantive choice they must make. The review is of that proposed combination, not a compulsory choice of one universal hook. Observe the standing early review before collateral production. After their response, update the case and continue the authorised task; do not restart strategy or request approval again for settled methodology.

### 5. Brief the outputs

Prepare the first-contact items the lane's `lane.md` selects from those defined in messaging.md, together with the required purposeful standalone image. Each item receives its own reader/buyer state, purpose, intended action, success measure, format/media and relevant inputs under messaging.md’s input contract. The same service argument is adapted to each placement; a PDF is not a short message pasted into a page.

### 6. Run the production chain for each item

Invoke the actual skills, read their instructions and follow their applicable requirements. Follow this production method for every collateral item:

1. `deep-research`: relevant channel/format, buyer behaviour, sales psychology and creative-effectiveness evidence that informs the item’s design, with each finding's evidence strength labelled.
2. `compound-engineering:ce-ideate`: generate and critique creative approaches for the item’s specific job.
3. `compound-engineering:ce-brainstorm`: develop the chosen approach into a clear brief/requirements.
4. `compound-engineering:ce-plan`: plan the deliverable, build and appropriate verification.
5. `compound-engineering:ce-work`: build the actual deliverable.
6. Sales, legal/claims, business-development and marketing reviews; fix and re-review findings until clean. Complete document/independent reviews where the invoked skills require them. Render and visually inspect finished visual items; internal Markdown does not need aesthetic rendering.

One invocation of a skill phase may cover several collateral items, with a distinct section and substantive treatment for each item's audience, purpose, concept, decisions and output. Keep the phase order and the actual skill requirements, and keep an independent review of the resulting items. A later phase references settled case/brief decisions and records only its new requirements, decisions, rejected options or implementation detail; preserve the exact evidence and reasoning the next agent needs, with current source pointers. Reuse inspected evidence and shared prospect context when relevant, while retaining each item’s substantive phases. Pass the relevant canonical inputs, prospect case and individual brief to producing/reviewing agents. A phase label is not evidence that its skill ran. Record what actually ran, any adaptation, review findings and fixes in the existing workings. Coordinating phases is assumed to save no cost and match no quality until measured. Use the documented exact-source fallback when a required skill is unavailable rather than silently substitute an improvised method.

### 7. Check and return the completed pack

Save prospect work and source/build files in the prospect's folder under `lanes/<lane>/prospects/`. Check the actual outputs against messaging.md’s required pack, sales-plan.md’s research coverage, the brand guidance and the production/review chain. Report missing items or genuine obstacles as outstanding rather than declare completion by implication.

When the pack is complete, set that company's `status` to `pack-ready` in the lane's `prospects.csv`, adding its row if missing. Before calling the pack complete, also confirm the WhatsApp draft is genuinely cold first contact, the standalone purposeful image exists (or a named obstacle remains outstanding), and any submission PDF follows PHP's company route. Record review findings and unresolved items in the prospect's existing workings; do not reopen settled owner decisions or claim unrun skill phases were completed.

### Working rules

- **File writes:** write substantive Markdown/HTML through the host's file-write/edit capability. Keep long sales or research prose out of shell command strings; a necessary shell step does file operations/rendering only and its result is verified before continuing. Use the known working host/path pattern; do not repeat a failed command unchanged.
- **Visual build:** reuse proven brand assets, embedded fonts and rendering commands. Before polishing a PDF/image, check the content's fit and reading order at the intended size, and decide whether an inline diagram helps this item; do not force a standalone diagram into the PDF if it becomes unreadable. Keep the purposeful standalone image and the final render inspection. This does not dictate one layout or justify removing substantive copy to fit a template.
- **Research tooling fallback:** if host-specific research/ledger scripts cannot run, list sources manually in the existing research/workings file with exact URLs, inspected claim support, access dates/status, evidence strength and material limits. State which tooling failed and what did not run; do not claim ledger/catalog validation. Source inspection and counterevidence still apply, and a script failure alone does not block the research.

Return links to the pack and selling case, a concise research/contact-coverage summary, review outcome, unresolved issues and measured usage with its limitations. Present the concrete outputs for the user’s assessment. Do not send, submit, call or otherwise contact the prospect as part of collateral preparation.
