# Outreach engine: implementation plan

Created: 17 October 2026
Status: engineering draft prepared from the operator’s component priorities and independent systems-architect/solutions-engineer review. The order and deferred scope are operator-directed; detailed design and release are not approved by this draft.

## Purpose and boundaries

Build the agent-assisted sales workflow component by component, preserving useful results and reducing avoidable effort. This is the engineering delivery plan, not a sales plan, strategy record or source of contact/message policy.

- Sales operating authority: `rules/sales-plan.md` in the business workspace (`WORKSPACE_DIR`).
- Contact component’s plan, decisions and evidence pointers: contact-discovery-plan.md.
- Strategy/stage status: `rules/business-model.md` in the workspace. Message rules: `rules/messaging.md`. Collateral production chain: the collateral-prep skill.
- The engine is this repository. Prospect and contact data stays in the business workspace, one folder per lane (see [README](../../README.md#safety)).

## Delivery priorities

These are development priorities, not the order a prospect flows through the eventual system.

Every component is first built as a version 1 and is not optimised. Each component run collects telemetry and feedback so that, once the chain is built (components 1–5 at version 1; component 6 is optional), that data drives optimisation, overall or per component.

| Component | Current state | Next work / acceptance | Dependencies and limits |
|---|---|---|---|
| 1. Collateral preparation and efficiency | Version 4 (27 Oct 2026, [2026-10-27-1217-feat-whatsapp-contacts-like-email-plan.md](2026-10-27-1217-feat-whatsapp-contacts-like-email-plan.md)): one first WhatsApp per listed WhatsApp number. Version 3 (26 Oct 2026, [2026-10-26-1737-feat-first-email-chain-v3-plan.md](2026-10-26-1737-feat-first-email-chain-v3-plan.md)): one first email per listed contact, each with its own inline image, and every route read from `contacts.md`. Version 2 (22 Oct 2026), under `rules/sales-plan.md`: restructured with the skill creator, method unchanged, contact method moved to contact-discovery. Two lane test runs (BCA contractors v2, job portals v2 test 1) each produced a reviewed pack under the lane model and the owner is satisfied. From PR anon0704/php-new-line#12 every run records telemetry and ends with a feedback handoff (`collateral-handoff.md`); the two test runs predate it. Not optimised | Reopen only for a specific defect or owner request. Optimisation is deferred until the chain is built and real-run telemetry and feedback exist | Accepted agent-assisted workflow, not a deployed controller or proven savings percentage |
| 2. Phone, email and LinkedIn discovery | Version 3 (27 Oct 2026, same plan as collateral version 4): a WhatsApp contacts list of at most two numbers, most direct first. Version 2 (26 Oct 2026, the email chain plan): an Email contacts list of at most two people, most senior first, and a known mailbox name tried on the working domain. Version 1 accepted (22 Oct 2026; PRs anon0704/php-new-line#10, #11, #12). Rounds C and D have run. Every run records telemetry and ends with a feedback handoff. Not optimised. Success measure and decisions: contact-discovery-plan.md | Optimisation deferred until the chain is built; the multi-prospect benchmark waits for telemetry and feedback from real runs | One supplied company identity; current contacts.md output. Multi-prospect benchmark comes after the chain is built |
| 3. Prospect scraping, identification and list maintenance | Version 1 accepted (24 Oct 2026; PRs anon0704/php-new-line#16–#28, plan [2026-10-22-1830-feat-prospect-engine-requirements-plan.md](2026-10-22-1830-feat-prospect-engine-requirements-plan.md)). Tested in twelve rounds on both lanes: refresh when due, 5 scored picks per run, agencies last, MNCs left out. Telemetry and handoff every run. Not optimised | Optimisation deferred until the chain is built | Supplies the 3 → 1, 2 handoff defined in [../architecture.md](../architecture.md), plus each lane's register, add-only status log and control log. Refresh keeps lapsed signals eligible instead of expiring them |
| 4. Collateral deployment | Version 1, approved 2026-10-27 after 11 test rounds (outreach-send skill and `scripts/outreach-send/`; plan: [2026-10-24-1930-feat-collateral-deployment-requirements-plan.md](2026-10-24-1930-feat-collateral-deployment-requirements-plan.md)). Version 2 adds the send list ([2026-10-27-1835-feat-send-list-plan.md](2026-10-27-1835-feat-send-list-plan.md)): day plan, move and swap, portal items, the portal run (in an app session; the headless hourly runner is not registered until hands-off submission is tested) and the 8:30 morning report. Not yet run for real: each sender is set up per machine (`docs/setup.md`) and the workspace rule changes await the owner | First real sends on one lane after setup passes. Open items (2026-10-27): several Claude in Chrome browsers are connected and are named only "Browser N", so a `chrome_browser:` lane line cannot match and a run may use a browser the owner is not watching (owner to disconnect unused ones); a sent email or WhatsApp stays listed in `send-queue.csv` (harmless, the send log refuses it) | Audit basis, within the legal daily cap of 27 email and WhatsApp messages, each message counted; replies stay with the lane's named reply owner |
| 5. Integration, wrapper and production release | Version 1 built (27 Oct 2026, [2026-10-27-1559-feat-chain-controller-plan.md](2026-10-27-1559-feat-chain-controller-plan.md)): the chain-run skill moves each prospect from its register status to one review batch, and the owner's one "yes" sends it. Chain test 1 (27 Oct 2026) ran the components joined by hand | Chain test 2 on one lane is the acceptance run; it measures each stage at Sonnet medium. The send list (order, swaps, cap, morning report) is a later brainstorm; unattended runs must solve how portal form-filling is permitted without broad bypass: in round 7 (2026-10-26) owner-set allow rules for the Chrome tools did not stop the Auto mode safety classifier refusing JobStreet screening drop-downs (salary, years of experience) as "Real-World Transactions", while uploads and radio clicks passed, and Ask mode would prompt on every other step, so the owner runs portal tests in bypass mode for now | Define minimal inputs/outputs now; defer detailed controller/scheduling choices. Production needs a named host and release target |
| 6. Responses and second contact onward | Optional later expansion | Scope only when commissioned, based on actual responses and handling needs; include stopping the same person, listed under two prospects, from receiving the same first contact twice (the send log checks per prospect, not per person) | Human response ownership before component 4 sending is required operationally; it does not require building component 6 first |
| 7. Website enquiry forms (future) | Not started; owner-requested future feature (26 Oct 2026) | Scope with ce-brainstorm when commissioned: submit the prospect's website enquiry/contact form with our proposal where the site has one | Uses the same send log, approval basis and daily cap as component 4 |
| 8. Job-portal application layout (future) | Not started; owner deferred it until deployment is proper (26 Oct 2026). Independent cold-outreach review recommends: proposal PDF in the resume slot with the company profile as its last page, never saved as the default resume, plus a cover letter of at most three sentences that opens by saying it is a company proposal, not a job application, and makes the first email's ask | Scope with ce-brainstorm when commissioned. First check JobStreet's cover letter options, what employers see first, and both portals' terms on company use of the form; screening questions must not be answered as if PHP were a candidate | Job-portals `lane.md` only; general rules unchanged |

## Flow and handoffs

The runtime flow and the handoffs between components are in [../architecture.md](../architecture.md). Each lane's `prospects.csv` and its add-only status log are the shared record of where every company stands; no system beyond that register is added for handoffs. Component 4 sets `sent`; component 6 will set `replied`, `meeting-booked` and `meeting-held`, and until it exists the agent sets them on the owner's word. Decisions still open:

- The form of component 5 (script, skill, Markdown or controller) and its host.

Decided with component 3: collateral-prep no longer identifies its own prospect; it and contact discovery start from the prospect folder the prospect engine creates. Decided with [2026-10-26-1737-feat-first-email-chain-v3-plan.md](2026-10-26-1737-feat-first-email-chain-v3-plan.md): contact discovery runs before collateral preparation, which reads `contacts.md`, so packs carry no bracket placeholders; older packs need a one-off clean-up.

## Definition of done and evidence

- Telemetry and feedback are a feature of every component build: each run collects timed phases, counts and native usage where available, and ends with a feedback handoff (bugs, inefficiencies, access problems, ideas; feedback, not instructions). Version 1 is accepted once the component works and collects these.
- A component can be accepted as assisted v1 with named limits. It need not be a script, and it does not become scaled automation by being called an engine.
- Every component reports completed scope and specific blocked or outstanding fields in the existing prospect workings; no universal register, schema framework or controller is needed to express this.
- Record actual output quality and errors, useful added routes or assets, available runtime/lookup/token costs, human interventions and preserved upstream/downstream requirements.
- Retain selected skill methods only where useful; eliminate duplicate context/reports/lookups rather than substantive prospect reasoning. No claimed savings without comparable measurements.
- For future executable components: test real inputs, authentication expiry, timeouts, partial results, wrong identity, duplicate work, interrupted runs, output preservation and recovery appropriate to the component. Exact tests belong in its implementation work, not a mandatory platform build now.
- Before component 5 production release: accepted component contracts and representative end-to-end evidence, named host/repository/operator, data/access handling, failure recovery and explicit release decision. Owner has not authorised automatic sending or purchases through this draft.

## Chain test 1 problems (future work)

Found in chain test 1 (27 Oct 2026, report in the lane's `reports/chain-test-1-2026-10-27.md`). Items 1, 3, 5 and 7 are fixed by the chain controller plan; the rest are open.

1. The angle rotation row had no owner, so parallel agents guessed it.
2. The website check reads JavaScript-rendered sites as live only when they respond.
3. The engine dropped facts it held: registry email, workheads, current name.
4. No officer or owner names without the paid ACRA extract.
5. The register kept a company's old name after a rename.
6. A lane that needs a mobile picks companies without one.
7. No rule for an Email contacts line that is only an inferred address or a role inbox.
8. Contact and collateral runs share one `workings.md` with no format.
9. Subagents at default effort skipped handoffs, stamps and sub-skills unless told to follow every step.
10. deep-research writes outside the prospect folder and cost 200–285k tokens for thin results.
11. sales:account-research searches US sources only.
12. The LinkedIn contact-info shortcut redirected.
13. The browser JavaScript tool blocks output with URL query strings, so WhatsApp-button numbers are hard to read.

## Next action

Scope each resumed component with ce-brainstorm, produce its ce-plan output and use ce-work on that bounded plan. A non-code production plan needs execution: knowledge-work; a software task needs an implementation-ready software plan. No whole-roadmap build is authorised.
