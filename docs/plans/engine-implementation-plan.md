# Outreach engine: implementation plan

Created: 17 October 2026
Status: engineering draft prepared from Letitia’s component priorities and independent systems-architect/solutions-engineer review. The order and deferred scope are owner-directed; detailed design and release are not approved by this draft.

## Purpose and boundaries

Build the agent-assisted sales workflow component by component, preserving useful results and reducing avoidable effort. This is the engineering delivery plan, not the Stage 7 sales plan, strategy record or another source of contact/message policy.

- Sales operating authority: ../final/sales-plan.md.
- Sales-plan review closed 18 October: ../archive/stage-7-sales-implementation-plan.md; current operating authority remains ../final/sales-plan.md.
- Contact component’s test plan/evidence pointers: contact-discovery-plan.md.
- Strategy/stage status: ../final/business-model.md. Message rules and collateral production chain retain their existing assigned homes.
- No software repository, execution controller, deployable service or production release is established by these Markdown artifacts. No Git on Drive. If code is commissioned, choose a separate appropriate repository and execution host; keep prospect contact data in its designated project store.

## Delivery priorities

These are development priorities, not the order a prospect flows through the eventual system.

| Component | Current state | Next work / acceptance | Dependencies and limits |
|---|---|---|---|
| 1. Collateral preparation and efficiency | Accepted v1 under final/sales-plan.md; existing prospect-collateral-brief.md retained | Reopen only for a specific defect or owner request; do not restart optimisation experiments | Accepted agent-assisted workflow, not a deployed controller or proven savings percentage |
| 2. Emails, phones and LinkedIn discovery | Earlier bounded source/contact passes and local email checks recorded; reusable brief prepared; 18 October contact-test reports for Pactumax and Dr. Who now exist and await full review | Owner assessment of this bounded assisted v1; use recorded gaps rather than demand all contacts resolve. Multi-domain verification reliability and portable executable verifier are unproven | One supplied company identity; current contacts.md output. Local SMTP was a diagnostic using existing Python, not an installed durable engine |
| 3. Prospect scraping, identification and list maintenance | Not a built repeatable engine; earlier agent searches are evidence only | Scope portals, entity/ad identities, deduplication, retained job evidence, refresh/expiry and selection/ranking with measurable output | Supplies one stable prospect identity/folder plus job evidence to components 1/2. No full schema/database choice made here |
| 4. Collateral deployment | Not implemented/tested by preparation runs | Specify authorised actions per channel, sender access, intended recipient/asset, approval, duplicate-send prevention, outcome/error record and a workable manual fallback | Consumes route readiness and approved collateral. No send authorised by this plan; name human owner for replies before sending, without commissioning response automation |
| 5. Integration, wrapper and production release | Deferred until components 1–4 are acceptable, as Letitia requested | Choose script/skill/Markdown/controller form and host; connect handoffs, test representative end-to-end cases and failure recovery, review release, then deploy to a named environment | Define minimal inputs/outputs now; defer detailed controller/scheduling/repository choices. “Main” and production require an actual software/release target, not a Drive-document metaphor |
| 6. Responses and second contact onward | Optional later expansion | Scope only when commissioned, based on actual responses and handling needs | Human response ownership before component4 sending is required operationally; it does not require building component6 first |

## Minimal component handoffs

- Identification → contact/collateral work: exact legal/company identity, domain/UEN where found, prospect folder and actual job/source evidence; avoid ambiguous cross-company records.
- Contact work → later use: consolidated contacts.md with provenance, role/entity, technical uncertainty, coverage and channel readiness; no automatic selection or sending implied.
- Collateral work → deployment: existing approved files and current intended recipient/channel/owner approval. The selling case and approved message rules retain their existing homes.
- Every component reports completed scope and specific blocked/outstanding fields in the existing prospect workings. No universal register, new schema framework or controller is required merely to express this handoff.

Runtime direction: identify/select a prospect → research contacts and relevant company/work context → create approved collateral → authorised deployment → human response handoff. Contact/context research can be coordinated; existing collateral brief’s identification scope remains unchanged until an expressly approved integration decision in component5. This plan does not silently remove its steps or change its fixed launch input.

## Definition of done and evidence

- A component can be accepted as assisted v1 with named limits. It need not be a script, and it does not become scaled automation by being called an engine.
- Record actual output quality and errors, useful added routes or assets, available runtime/lookup/token costs, human interventions and preserved upstream/downstream requirements.
- Retain selected skill methods only where useful; eliminate duplicate context/reports/lookups rather than substantive prospect reasoning. No claimed savings without comparable measurements.
- For future executable components: test real inputs, authentication expiry, timeouts, partial results, wrong identity, duplicate work, interrupted runs, output preservation and recovery appropriate to the component. Exact tests belong in its implementation work, not a mandatory platform build now.
- Before component5 production release: accepted component contracts and representative end-to-end evidence, named host/repository/operator, data/access handling, failure recovery and explicit release decision. Owner has not authorised automatic sending or purchases through this draft.

## Stage 7 and next action

Independent reviews agree: close the sales-planning chapter separately from technical delivery. Stages 3–6 recorded conclusions are complete; component1 accepted v1; Stage7 operating-plan review was subsequently closed on 18 October for the expressly approved directions. Stages8–9 planning reviews were subsequently closed with outstanding production/live-account work retained; full call-prep guidance was skipped/deferred by the owner.

The original nine-stage Business and Go-to-Market Review is now closed for its recorded planning/approval scope. Stage8 production remains outstanding and Stage9 added call-prep was explicitly skipped/deferred. The original-review prerequisite for returning to component priorities is cleared; a bounded next task still needs its appropriate CE scope and actual authority. This roadmap is not a single executable software plan: scope each resumed component with ce-brainstorm, produce its appropriate ce-plan output and use ce-work on that bounded plan. A non-code production plan needs execution: knowledge-work; a software task needs an implementation-ready software plan in an appropriate code workspace. No whole-roadmap build is authorised.

## Independent review record

- Systems architect: six priorities sound; distinguish build order from runtime order; one engineering plan separate from sales draft; minimum handoffs now, wrapper later; actual Stage7 closeout still needed.
- Solutions engineer: prose-based assisted workflow can be useful v1; local diagnostic is not a portable executable tool; preserve accepted collateral workflow; consolidate stale rules/current contact statuses; bounded alternatives, not unproven popularity rankings.
- Both reviews were read-only. Their recommendations informed this draft; acceptance/release decisions remain with Letitia. No new paid tool, repository, orchestrator or deployment was created.

Editing verification, 17 October: a paragraph-boundary edit accidentally truncated business-model.md during this task. Its content was recovered from exact prior read outputs plus recorded later edits; an independent reviewer found no mismatch across 305 observed pre-edit lines. Canvas, workflow and dated history were restored before a narrowly matched status/history update. Original trailing whitespace/byte identity is not claimed. Future edits in this work use unique literal anchors and whole-document structural checks before writing.
