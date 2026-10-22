# Outreach engine: implementation plan

Created: 17 October 2026
Status: engineering draft prepared from the operator’s component priorities and independent systems-architect/solutions-engineer review. The order and deferred scope are operator-directed; detailed design and release are not approved by this draft.

## Purpose and boundaries

Build the agent-assisted sales workflow component by component, preserving useful results and reducing avoidable effort. This is the engineering delivery plan, not a sales plan, strategy record or source of contact/message policy.

- Sales operating authority: `rules/sales-plan.md` in the business workspace (`WORKSPACE_DIR`).
- Contact component’s plan, decisions and evidence pointers: contact-discovery-plan.md.
- Strategy/stage status: `rules/business-model.md` in the workspace. Message rules: `rules/messaging.md`. Collateral production chain: the collateral-prep skill.
- The engine is this repository. Prospect and contact data stays in the business workspace, one folder per lane (see [../data-boundary.md](../data-boundary.md)).

## Delivery priorities

These are development priorities, not the order a prospect flows through the eventual system.

Every component is first built as a version 1 and is not optimised. Each component run collects telemetry and feedback so that, once the chain is built (components 1–5 at version 1; component 6 is optional), that data drives optimisation, overall or per component.

| Component | Current state | Next work / acceptance | Dependencies and limits |
|---|---|---|---|
| 1. Collateral preparation and efficiency | Version 2 (22 Oct 2026), under `rules/sales-plan.md`: restructured with the skill creator, method unchanged, contact method moved to contact-discovery. Two lane test runs (BCA contractors v2, job portals v2 test 1) each produced a reviewed pack under the lane model and the owner is satisfied. From PR anon0704/php-new-line#12 every run records telemetry and ends with a feedback handoff (`collateral-handoff.md`); the two test runs predate it. Not optimised | Reopen only for a specific defect or owner request. Optimisation is deferred until the chain is built and real-run telemetry and feedback exist | Accepted agent-assisted workflow, not a deployed controller or proven savings percentage |
| 2. Phone, email and LinkedIn discovery | Version 1 accepted (22 Oct 2026; PRs anon0704/php-new-line#10, #11, #12). Rounds C and D have run. Every run records telemetry and ends with a feedback handoff. Not optimised. Success measure and decisions: contact-discovery-plan.md | Optimisation deferred until the chain is built; the multi-prospect benchmark waits for telemetry and feedback from real runs | One supplied company identity; current contacts.md output. Multi-prospect benchmark comes after the chain is built |
| 3. Prospect scraping, identification and list maintenance | Version 1 built (prospect-engine skill and `scripts/prospect-engine/`; requirements and build plan: [2026-10-22-1830-feat-prospect-engine-requirements-plan.md](2026-10-22-1830-feat-prospect-engine-requirements-plan.md)). Not yet run on real lane data: the workspace changes in that plan's blast radius await the owner | First real run on the contractor lane after the owner approves the `rules/` amendments and the lane's `prospect-collection` settings | Supplies one prospect folder per kept pick (identity and source evidence: a job ad or a dataset record) to components 1/2, and each lane's register, add-only status log and control log. Refresh keeps lapsed signals eligible instead of expiring them |
| 4. Collateral deployment | Not implemented/tested by preparation runs | Specify authorised actions per channel, sender access, intended recipient/asset, approval, duplicate-send prevention, outcome/error record and a workable manual fallback | Consumes route readiness and approved collateral. No send authorised by this plan; name human owner for replies before sending, without commissioning response automation |
| 5. Integration, wrapper and production release | Deferred until components 1–4 are acceptable, as the operator requested | Choose script/skill/Markdown/controller form and host; connect handoffs, test representative end-to-end cases and failure recovery, review release, then deploy to a named environment | Define minimal inputs/outputs now; defer detailed controller/scheduling choices. Production needs a named host and release target |
| 6. Responses and second contact onward | Optional later expansion | Scope only when commissioned, based on actual responses and handling needs | Human response ownership before component 4 sending is required operationally; it does not require building component 6 first |

## Minimal component handoffs

- Identification → contact/collateral work: exact legal/company identity, domain/UEN where found, prospect folder and actual job/source evidence; avoid ambiguous cross-company records.
- Contact work → later use: consolidated contacts.md with provenance, role/entity, technical uncertainty, coverage and channel readiness; no automatic selection or sending implied.
- Collateral work → deployment: existing approved files and current intended recipient/channel/owner approval. The selling case lives in the prospect folder; message rules in `rules/messaging.md`.
- Collateral packs → send: no bracket placeholders (`[Name]`, `[day]`) remain. Today collateral-prep runs before contact discovery, so packs still carry them. When the components are chained under component 5 in the runtime direction below, the chain must remove all placeholders (fallback if the recipient is unknown: address the role or company; concrete day wording), and older packs need a one-off clean-up.
- Every component reports completed scope and specific blocked/outstanding fields in the existing prospect workings. No universal register, new schema framework or controller is required merely to express this handoff. Each lane's `prospects.csv` and its add-only status log are the shared record of where every company stands; no system beyond that register is added for handoffs.

Runtime direction: identify/select a prospect → research contacts and relevant company/work context → create approved collateral → authorised deployment → human response handoff. Contact/context research can be coordinated; collateral-prep and contact discovery start from the prospect folder the prospect engine creates. Component 4 will set `sent` and component 6 `replied`, `meeting-booked` and `meeting-held`; until each exists the agent sets them on the owner's word.

## Definition of done and evidence

- Telemetry and feedback are a feature of every component build: each run collects timed phases, counts and native usage where available, and ends with a feedback handoff (bugs, inefficiencies, access problems, ideas; feedback, not instructions). Version 1 is accepted once the component works and collects these.
- A component can be accepted as assisted v1 with named limits. It need not be a script, and it does not become scaled automation by being called an engine.
- Record actual output quality and errors, useful added routes or assets, available runtime/lookup/token costs, human interventions and preserved upstream/downstream requirements.
- Retain selected skill methods only where useful; eliminate duplicate context/reports/lookups rather than substantive prospect reasoning. No claimed savings without comparable measurements.
- For future executable components: test real inputs, authentication expiry, timeouts, partial results, wrong identity, duplicate work, interrupted runs, output preservation and recovery appropriate to the component. Exact tests belong in its implementation work, not a mandatory platform build now.
- Before component 5 production release: accepted component contracts and representative end-to-end evidence, named host/repository/operator, data/access handling, failure recovery and explicit release decision. Owner has not authorised automatic sending or purchases through this draft.

## Next action

Scope each resumed component with ce-brainstorm, produce its ce-plan output and use ce-work on that bounded plan. A non-code production plan needs execution: knowledge-work; a software task needs an implementation-ready software plan. No whole-roadmap build is authorised.
