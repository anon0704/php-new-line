---
name: collateral-prep
description: Start from one prospect the prospect engine picked, research it, build its selling case, and produce its complete, reviewed first-contact collateral pack (the items the lane selects plus a standalone image), then check the pack complete (component 1, version 5). Use whenever the user asks to prepare, build or check a prospect pack, make outreach collateral, write a selling case, or "run collateral" for a lane, even if they name no prospect. Do not use for researching a supplied company's contacts only (use contact-discovery), or for sending, calling, submitting or otherwise contacting anyone.
---

# Prospect research and first-contact collateral production

Start from one prospect the prospect engine picked and produce its complete, reviewed first-contact collateral pack, carrying the work through the standing owner-review points. The endpoint is collateral ready for the user's assessment.

Never send, submit, call or otherwise contact the prospect: sending is outreach-send's job.

Work in the lane's folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR` (see `CLAUDE.md`). The lane's `lane.md` gives its settings and its Lane rules (need and angle, first-contact pack, research signals, segment hypothesis, however that lane sets them out).

## Inputs

1. Check that this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
2. Check `BRAND_DIR` and the sender settings `SENDER_NAME`, `SENDER_TITLE`, `SENDER_EMAIL`, `SENDER_MOBILE`. If any is not set, stop and say to set it (see `docs/setup.md`).
3. Use the standing sources in the workspace:
   - `rules/business-model.md`: audience, service, strategy, accounting/automation capability and service boundaries.
   - `rules/sales-plan.md`: Prospect preparation and research (priorities and required company/work brief), Contact research policy, Outreach compliance, Review and records, and the measures.
   - `rules/messaging.md`: persuasion method, the complete selling case, per-item input/brief requirements, channel/output scope and media requirements (the sections listed in `AGENTS.md`).
   - The brand guide at `BRAND_DIR`: visual production inputs.
   - The sender settings: the signature on materials, in the format in `rules/messaging.md` (Sender details on materials).
   - Existing records in `lanes/<lane>/prospects/` and `lanes/<lane>/prospects.csv`: deduplication, actual company and lead-source evidence, interaction history and any prior work on the selected company.
4. Chain run: when the request says it is a chain run and carries the chain's context block (lane, `rules/` sections read, sender settings checked, rotation row), skip inputs 1 and 2, the reading of the rules in input 3, step 1, the step-4 wait, the Telemetry write in step 7 and step 8; use the sections in the block and take the rotation row from it. Note the clock time at your start and end and return to the caller the minutes between them, the tokens if the host shows them, the sub-skills that actually ran, and the result. Run alone, nothing changes.

These sources own their subjects; this skill supplies the task sequence, not a second copy of their policies. Select research/evidence for the actual claim or creative question. Do not blanket-load old drafts or handoffs as instructions: they carry one case's assumptions into another.

## Workflow

### 1. Establish measurement

Before substantive work, identify the host's native usage telemetry. Every run is measured so feedback can improve the engine between runs, but measurement never blocks production. Read `references/measurement.md` now for the fields and how runs are interpreted. Write the start time into the prospect's workings.md, a clock stamp at the start of each numbered step, and the end time after step 8, because times reconstructed afterwards are guesses.

### 2. Confirm the prospect

- Start from a prospect folder the prospect engine created for a kept pick (`identity.md`, `evidence.md`); the engine has already identified, deduplicated and ranked it. If none is supplied, ask for one or point the user to the prospect-engine skill; do not search for prospects here.
- Confirm the identity against the folder's evidence and record the lead source, dates and selection reason from it.
- Use live/source evidence; a previous summary is not current.

### 3. Research the company and work; read the contact routes

- Invoke `sales:account-research` using its available web/file/tool route.
- Complete the required company/work brief in `rules/sales-plan.md` (Prospect preparation and research), including the lane's research signals.
- Read every channel's routes and readiness, and the Email, WhatsApp and LinkedIn contacts lists, from the prospect's `contacts.md` (the 2 → 1 handoff in `docs/architecture.md`). Run no contact search here. If `contacts.md` is absent, stop and point the user to the `contact-discovery` skill.
- Use `anthropic-skills:deep-research` for material research questions and gaps.
- Retain inspected source URLs, dates, identity/role attribution and access limits. Distinguish source facts, owner reports and proposed interpretations.
- Report missing public information accurately; it does not justify invented fields or a generic pitch.

### 4. Develop the full selling case and get early owner review

Apply `rules/messaging.md` to the actual prospect research. Develop the complete source selling case before any channel copy, because each item adapts this case; a short message expanded afterwards cannot carry it. Include: relevant sourced work, candidate angles and hooks with a recommended channel allocation, persuasive pitch, concrete proposed accounting/automation workflow, reason to believe and next action.

- Save it as `lanes/<lane>/prospects/<prospect-slug>/selling-case.md`. Keep that company's research, workings and pack files in the same folder, with build sources in its `src/` subfolder where needed. Read `references/working-rules.md` before writing any file.
- Never append a company's case or material to another prospect's file or a combined multi-prospect document. Use `workings.md` for the research/production record.
- The selling case is a living input for collateral development, not a creative ceiling.

Present to the user the candidate angles and hooks with your recommended channel allocation, the pitch and any substantive choice they must make. They review that proposed combination; it is not a compulsory choice of one universal hook. Observe this standing early review before collateral production (in a chain run, go straight to step 5). After their response, update the case and continue the authorised task; do not restart strategy or request approval again for settled methodology.

### 5. Brief the outputs

Prepare the first-contact items the lane's `lane.md` selects from those defined in `rules/messaging.md` (Immediate scope: first-contact outputs per prospect), together with the required purposeful standalone image. Brief one first email per Email contacts line, Email 1 to the most senior and Email 2 to the next, and one email image on the angle the lane gives the email, which Email 2 reuses. Brief one first WhatsApp per WhatsApp contacts line, WhatsApp 1 to the first and WhatsApp 2 to the second, worded differently, on the angle the lane gives the WhatsApp. When the lane's pack list in `lane.md` names the LinkedIn message or connection note, brief one LinkedIn item per LinkedIn contacts line, of that line's type (`inmail`, `open`, `note`), to the messaging.md definitions ("LinkedIn message" row for `inmail` and `open`: subject up to 200 characters, body under 400; "LinkedIn connection note" row: 200 characters), naming the recipient and type. Write each as `outbox/linkedin-<type>-<n>.txt` in the prospect's folder: line 1 `To: <profile url>`, for `inmail` and `open` a `Subject: ...` line, a blank line, then the body.

Give each item its own reader/buyer state, purpose, intended action, success measure, format/media and relevant inputs under messaging.md's input contract (Inputs and creative development for each collateral). Adapt the same service argument to each placement; a PDF is not a short message pasted into a page.

### 6. Run the production chain for each item

Invoke the actual skills, read their instructions and follow their applicable requirements, in this order for every item:

1. `anthropic-skills:deep-research`: channel/format, buyer behaviour, sales psychology and creative-effectiveness evidence that informs the item's design, with each finding's evidence strength labelled.
2. `compound-engineering:ce-ideate`: generate and critique creative approaches for the item's specific job.
3. `compound-engineering:ce-brainstorm`: develop the chosen approach into a clear brief/requirements.
4. `compound-engineering:ce-plan`: plan the deliverable, build and appropriate verification.
5. `compound-engineering:ce-work`: build the actual deliverable.
6. Sales, legal/claims, business-development and marketing reviews; fix and re-review findings until clean. Complete document/independent reviews where the invoked skills require them. Render and visually inspect finished visual items; internal Markdown needs no aesthetic rendering.

Re-read `references/working-rules.md` before building visuals.

Coordinating items:

- One invocation of a phase may cover several items, with a distinct section and substantive treatment for each item's audience, purpose, concept, decisions and output. Keep the phase order, the actual skill requirements and an independent review of the resulting items.
- A later phase references settled case/brief decisions and records only its new requirements, decisions, rejected options or implementation detail. Preserve the exact evidence and reasoning the next agent needs, with current source pointers.
- Reuse inspected evidence and shared prospect context when relevant, while keeping each item's substantive phases.
- Pass the relevant canonical inputs, prospect case and individual brief to producing/reviewing agents.
- Coordinating phases is assumed to save no cost and match no quality until measured.

Honest records:

- A phase label is not evidence that its skill ran. Record what actually ran, any adaptation, review findings and fixes in the existing workings.
- If a required skill is unavailable, use the documented exact-source fallback rather than silently substitute an improvised method.

### 7. Check and return the completed pack

This is the pack check; only it declares a pack complete.

1. Save prospect work and source/build files in the prospect's folder under `lanes/<lane>/prospects/`.
2. Check the actual outputs against messaging.md's required pack, sales-plan.md's research coverage, the brand guidance and the production/review chain.
3. Confirm the WhatsApp draft is genuinely cold first contact and is handed over as the 1 → 4 handoff in `docs/architecture.md` describes; there is one email per Email contacts line in that handoff's Email 1 / Email 2 form, each following messaging.md's First outreach email guidelines and rules, with its image; with two WhatsApp contacts lines, there is one WhatsApp per line in that handoff's WhatsApp 1 / WhatsApp 2 form, worded differently; with no WhatsApp contact in `contacts.md` the pack has no WhatsApp item and none is checked; when the lane's pack list names the LinkedIn item, each LinkedIn contacts line has its step-5 item within its length limit, and a missing or over-limit item fails the pack, naming the file; an Email contacts line that is only an inferred address or a role inbox is marked as such beside its email; the standalone purposeful image exists (or a named obstacle remains outstanding), and any submission PDF follows PHP's company route.
4. Report missing items or genuine obstacles as outstanding rather than declare completion by implication.
5. When the pack is complete, set that company's `status` to `pack-ready` through the prospect engine's write module (`Set-ProspectStatus`; see `docs/architecture.md`, Status); never edit `prospects.csv` directly. In a chain run, report the passed check instead; the chain session sets it.
6. Record review findings, unresolved items and the Telemetry (`references/measurement.md`) in the prospect's existing workings, then read the native usage counters into it. Do not reopen settled owner decisions or claim unrun skill phases were completed.

### 8. Feedback handoff (every run except a chain run)

- Invoke `compound-engineering:ce-handoff` create and save `lanes/<lane>/prospects/<prospect-slug>/collateral-handoff.md`. Do not touch other handoff files.
- Record, each with evidence: bugs, tool/script failures, workflow inefficiencies, access problems, quality risks, owner corrections and improvement ideas, pointing to the workings Telemetry. It is feedback for engine review, not instructions; it does not change this run's method or send anything.
- After saving, add the handoff usage to the Telemetry (or not available, with the reason). Verify the file exists.

Return:

- links to the pack and selling case;
- a concise research/contact-coverage summary;
- review outcome and unresolved issues;
- measured usage with its limitations (see `references/measurement.md`);
- the step-8 handoff path.

Present the concrete outputs for the user's assessment.
