---
execution: knowledge-work
---

# Contact discovery: component 2 plan

Sub-plan of [engine-implementation-plan.md](engine-implementation-plan.md) (component 2). Updated 21 October 2026 with Letitia's decisions.

## Read first

- Operating method and success definition: `rules/sales-plan.md` in the workspace, Business-contact coverage and Contact-discovery method. This plan never restates them.
- Reusable task: [../../.claude/skills/contact-discovery/SKILL.md](../../.claude/skills/contact-discovery/SKILL.md).
- Tool research (background only): `evidence/contact-discovery-research.md` in the workspace.

## Goal

Singapore mobile numbers (8xxx xxxx / 9xxx xxxx) tied to the prospect company or a related person, found per prospect. Emails and LinkedIn are secondary. No verification step; published/inferred labels only.

## Decisions (Letitia, 21 Oct)

- Search is fuzzy and keyword-led, not limited to exact name/UEN.
- Email verification (SMTP, hosted verifiers) is dropped. Email inference stays, labelled inferred.
- Paid data only as a fixed-cost subscription that scales to any volume. No per-lookup, per-credit or per-extract buying (so no BizFile extracts).
- Check Chrome connection and LinkedIn login before each round.
- Check the DNC Registry before any WhatsApp/SMS marketing message.

## Evidence so far

Four prospects worked (Pactumax, Dr Who, Victory Marine, Vitafresh). The two instrumented rounds (18 Oct) added 0 new routes; both lost LinkedIn and SMTP access. Most productive sources: supplier/partner directories, RecordOwl People tab (the only mobiles found), logged-in LinkedIn. Per-prospect detail lives in each prospect folder's `contacts.md` and `contact-handoff.md` in the workspace.

## Workstreams

| # | Work | Output | Status |
|---|---|---|---|
| A | Mobile-source research (done 21 Oct): `evidence/mobile-source-research.md` in the workspace. Only BCA contractor open data was measured (~42% show 8/9); websites, Google Maps and Facebook are likeliest but untested; chambers, ACRA aggregators and marketplaces yield ~nothing | Top sources folded into the sales-plan method; next tests listed in the research file | Done; sector sampling, Google Maps and real-Google query tests remain |
| B | Real-browser access for masked fields: Claude in Chrome (reuses the logged-in Chrome). Headless Playwright tested 21 Oct: blocked by Cloudflare on SGPBusiness, so not adopted | Tooling prerequisites: pending architecture review | Done |
| C | Test round on one prospect using the updated SKILL.md, then assess | `contact-handoff.md` for that prospect; owner assessment | Next |
| D | Later: multi-prospect benchmark and a workflow Letitia is satisfied with | Accepted assisted v1 with named limits | After C |

## Not claimed

No measured improvement, cost saving or coverage guarantee. Wrapper/integration stays with component 5.
