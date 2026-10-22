---
name: contact-discovery
description: Find Singapore mobile numbers, other phones, emails and LinkedIn routes for one supplied company (component 2, in testing). Use when asked to research a prospect's contacts.
---

# Prospect contact discovery

## Task

For one supplied prospect, find Singapore mobile numbers (8xxx xxxx or 9xxx xxxx, personal or business) tied to the company or a related person; that is the success measure. Also collect other phones, emails and LinkedIn routes. Consolidate the current findings, and return an actionable summary with unresolved limits. This task does not send messages, submit applications, call, or produce collateral.

Work in the lane's folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR` (see `CLAUDE.md`).

## Inputs

- Check that this session runs in the engine repository and `WORKSPACE_DIR` is set; if not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
- Read `rules/sales-plan.md` in the workspace: Business-contact coverage; Contact-discovery method and reusable task; Contact testing: measurement and round report; Review and records; Channel-specific send readiness. These own the method, inference limits, current contact record and access/sending authority.
- Use `rules/business-model.md` for relevant buyer/service context without reopening strategy.
- Use the supplied company name, domain, UEN or existing prospect folder in `lanes/<lane>/prospects/`. Search fuzzily (name variants, aliases, owner/staff names plus phone/mobile/WhatsApp keywords), not only exact name and UEN. Ask only if the company cannot be identified. If no prospect is supplied, request its identity once. Independent prospect selection is a separate component.
- Read that prospect’s existing contacts.md first; inspect relevant workings/lead-source evidence only for the actual baseline or gap. Do not load other prospects, old handoffs or drafts as operating rules.

## Work sequence

0. Access pre-check first: Chrome connection and LinkedIn login. Ask the user running the lane to fix them while public research runs.
1. Establish the actual company identity, baseline coverage, missing useful fields and available browser/tool/runtime access. Identify available native usage measures; missing telemetry does not stop research.
2. Apply the current contact method in sales-plan.md. Invoke `sales:account-research` (company and people), `prospecting` (sources and enrichment) and `deep-research` (material gaps) as skills; preserve the approved task scope. Reuse resolved results, research company and people routes, and follow material source-derived leads.
3. Derive clearly labelled inferred email candidates per sales-plan.md. No verification step, SMTP probe or paid lookup. Tag every contact published or inferred and to the company or person it relates to.
4. Merge all useful current findings into lanes/<lane>/prospects/<prospect-slug>/contacts.md. Keep a short Start here summary, exact sources and inspection/access dates, people/roles/entities, current technical statuses, former/related/historical findings, coverage/gaps and channel readiness. Do not append a second competing contact inventory to workings.md.
5. Record dated method, meaningful rejected options, source/access failures, new versus reused findings and review reasoning in the existing prospect workings.md. For contact-testing runs, apply sales-plan.md’s Contact testing: measurement and round report: capture baseline/access conditions, phase-level native usage where available, lookup effort/interventions, distinct useful additions, quality/rework and limitations. Reuse native logs; unavailable measurements do not block research. No new register or routine production report files.
6. Review source support, wrong-company/person matches, duplicate inflation, inferred/published labels and outdated statuses. Fix the current record. State the stopping basis; never describe incomplete access as exhaustive coverage.
7. Return the contacts.md link, best available routes and their limitations, distinct useful additions, source gaps, review outcome and actual measured effort/cost where available. Leave existing collateral and the collateral-prep skill untouched. Hand off route information for later collateral/deployment; do not execute those components.

8. For a contact-testing run, invoke compound-engineering:ce-handoff create at completion and save lanes/<lane>/prospects/<prospect-slug>/contact-handoff.md under the standing test-closeout requirements. Include the producing agent’s evidence-based improvement recommendations, drawbacks/quality risks and proposed checks, plus any owner corrections. Verify the report exists and return its path and resume command. Keep the collateral handoff.md unchanged; recommendations do not alter this fixed run’s method. Routine scaled production does not require this test report.

Use this skill unchanged for subsequent prospects. Prospect identity and existing evidence are the variable inputs; current operating directions remain in `rules/`.
