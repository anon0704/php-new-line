# Outreach engine: implementation plan

Created: 17 October 2026
Status: engineering draft prepared from the operator’s component priorities and independent systems-architect/solutions-engineer review. The order and deferred scope are operator-directed; detailed design and release are not approved by this draft.

## Purpose and boundaries

Build the agent-assisted sales workflow component by component, preserving useful results and reducing avoidable effort. This is the engineering delivery plan, not a sales plan, strategy record or source of contact/message policy.

- Sales operating authority: `rules/sales-plan.md` in the business workspace (`WORKSPACE_DIR`).
- Contact component’s test plan/evidence pointers: contact-discovery-plan.md.
- Strategy/stage status: `rules/business-model.md` in the workspace. Message rules: `rules/messaging.md`. Collateral production chain: the collateral-prep skill.
- The engine is this repository. Prospect and contact data stays in the business workspace, one folder per lane (see [../data-boundary.md](../data-boundary.md)).

## Delivery priorities

These are development priorities, not the order a prospect flows through the eventual system.

| Component | Current state | Next work / acceptance | Dependencies and limits |
|---|---|---|---|
| 1. Collateral preparation and efficiency | Accepted v1 under `rules/sales-plan.md`. On 22 Oct 2026 the skill was restructured with the skill creator (format change, method unchanged; contact method moved to contact-discovery). Two lane test runs (BCA contractors v2, job portals v2 test 1) each produced a reviewed pack under the lane model; the owner is satisfied and v1 stands | Reopen only for a specific defect or owner request; do not restart optimisation experiments | Accepted agent-assisted workflow, not a deployed controller or proven savings percentage |
| 2. Phone, email and LinkedIn discovery | In testing. Success measure and decisions: contact-discovery-plan.md | Directory research and browser-access recommendation, then one test round using the updated skill, then owner assessment | One supplied company identity; current contacts.md output. Multi-prospect benchmark comes after the test round |
| 3. Prospect scraping, identification and list maintenance | Not a built repeatable engine; earlier agent searches are evidence only | Scope portals, entity/ad identities, deduplication, retained job evidence, refresh/expiry and selection/ranking with measurable output | Supplies one stable prospect identity/folder plus job evidence to components 1/2. No full schema/database choice made here |
| 4. Collateral deployment | Not implemented/tested by preparation runs | Specify authorised actions per channel, sender access, intended recipient/asset, approval, duplicate-send prevention, outcome/error record and a workable manual fallback | Consumes route readiness and approved collateral. No send authorised by this plan; name human owner for replies before sending, without commissioning response automation |
| 5. Integration, wrapper and production release | Deferred until components 1–4 are acceptable, as the operator requested | Choose script/skill/Markdown/controller form and host; connect handoffs, test representative end-to-end cases and failure recovery, review release, then deploy to a named environment | Define minimal inputs/outputs now; defer detailed controller/scheduling choices. Production needs a named host and release target |
| 6. Responses and second contact onward | Optional later expansion | Scope only when commissioned, based on actual responses and handling needs | Human response ownership before component4 sending is required operationally; it does not require building component6 first |

## Minimal component handoffs

- Identification → contact/collateral work: exact legal/company identity, domain/UEN where found, prospect folder and actual job/source evidence; avoid ambiguous cross-company records.
- Contact work → later use: consolidated contacts.md with provenance, role/entity, technical uncertainty, coverage and channel readiness; no automatic selection or sending implied.
- Collateral work → deployment: existing approved files and current intended recipient/channel/owner approval. The selling case lives in the prospect folder; message rules in `rules/messaging.md`.
- Every component reports completed scope and specific blocked/outstanding fields in the existing prospect workings. No universal register, new schema framework or controller is required merely to express this handoff.

Runtime direction: identify/select a prospect → research contacts and relevant company/work context → create approved collateral → authorised deployment → human response handoff. Contact/context research can be coordinated; collateral-prep keeps its own prospect-identification step until an approved integration decision in component 5.

## Definition of done and evidence

- A component can be accepted as assisted v1 with named limits. It need not be a script, and it does not become scaled automation by being called an engine.
- Record actual output quality and errors, useful added routes or assets, available runtime/lookup/token costs, human interventions and preserved upstream/downstream requirements.
- Retain selected skill methods only where useful; eliminate duplicate context/reports/lookups rather than substantive prospect reasoning. No claimed savings without comparable measurements.
- For future executable components: test real inputs, authentication expiry, timeouts, partial results, wrong identity, duplicate work, interrupted runs, output preservation and recovery appropriate to the component. Exact tests belong in its implementation work, not a mandatory platform build now.
- Before component5 production release: accepted component contracts and representative end-to-end evidence, named host/repository/operator, data/access handling, failure recovery and explicit release decision. Owner has not authorised automatic sending or purchases through this draft.

## Next action

Scope each resumed component with ce-brainstorm, produce its ce-plan output and use ce-work on that bounded plan. A non-code production plan needs execution: knowledge-work; a software task needs an implementation-ready software plan. No whole-roadmap build is authorised.
