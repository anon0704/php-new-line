---
name: contact-discovery
description: Find Singapore mobile numbers, other phones, emails and LinkedIn routes (owners, directors, finance/admin decision-makers) for one supplied prospect company, and record them in its contacts.md (component 2, version 4). Use whenever the user asks to find a prospect's phone, mobile, WhatsApp, email, LinkedIn, owner or decision-maker, to "run contact discovery", "research contacts" or "run round C" for a company, even if they only name the company. Do not use for choosing prospects, making collateral (use collateral-prep), or sending, calling or messaging anyone.
---

# Prospect contact discovery

For one supplied prospect, find Singapore mobile numbers (as defined by the sales plan's Contact research policy), plus other phones, emails and LinkedIn routes. Consolidate current findings in `contacts.md` and return an actionable summary with unresolved limits.

This skill never sends messages, submits applications, calls, or produces collateral: sending is outreach-send's job, and collateral has its own skill.

Work in the lane's folder, `<WORKSPACE_DIR>/lanes/<lane>/`, resolving every workspace path from `WORKSPACE_DIR` (see `CLAUDE.md`).

## What counts as a mobile

- Use any Singapore-format mobile found in a source relevant to the company, even if it appears only in page code such as a `tel:` link. Record where it was seen; do not omit it for lack of confirmation. A sourced, labelled lead is more useful than a silent gap.
- Exclude non-Singapore numbers and obvious template placeholders (for example a US-format `tel:` number in a website template).

## Inputs

1. Check that this session runs in the engine repository and `WORKSPACE_DIR` is set. If not, stop and say to reopen Claude Code in the repo clone. Then read `AGENTS.md` in this repository.
2. Read `rules/sales-plan.md` in the workspace: Contact research policy, Outreach compliance, and Review and records. They set the success measure, spending and tool limits, compliance rules and sending authority; follow them rather than any limit you assume.
3. Read the lane's `lane.md`: its contact source and any open datasets it names. If it names none, skip the open-dataset steps.
4. Use `rules/business-model.md` for relevant buyer/service context without reopening strategy.
5. Identify the prospect from its folder in `lanes/<lane>/prospects/`, which the prospect engine created with `identity.md` and `evidence.md`, or from a supplied company name, domain or UEN.
   - Ask only if the company cannot be identified; if no prospect is supplied, request its identity once. Prospect selection is the prospect engine's job. This skill records its result in `contacts.md` and does not change the prospect's status.
6. Read that prospect's existing `contacts.md` first. Inspect relevant workings/lead-source evidence only for the actual baseline or gap. Reuse current findings and disclose older evidence.
   - Do not redo targeting, scrape the whole market, regenerate collateral, copy another prospect's contacts, or load other prospects, old handoffs or drafts as operating rules. They waste effort and leak one case's assumptions into another.
7. Chain run: when the request says it is a chain run and carries the chain's context block (lane, `rules/` sections read, sender settings checked, rotation row), skip input 1, the reading of `rules/` and `lane.md` in inputs 2 to 4 (use the sections in the block), the Telemetry writes in steps 0, 5 and 6, and step 8. Note the clock time at your start and end and return to the caller the minutes between them, the tokens if the host shows them, the sub-skills that actually ran, and the result. Run alone, nothing changes.

**Search fuzzily throughout.** Use brand, trading-name and legal-name variants, abbreviations, domain, UEN, and owner/director/staff names with keywords such as phone, mobile, WhatsApp, call, contact. Small businesses are listed inconsistently, so exact-match queries are one query family, never the limit.

## Workflow

### 0. Access pre-check (before any research)

- Write the run's start time into workings.md (see `references/telemetry.md`); do this at the start of each numbered step below too (steps 1–8, and 2a, 2c and 3a, matching the Per phase list in `references/telemetry.md`), and the end time after step 8, because times reconstructed afterwards are guesses.
- Confirm Claude in Chrome is connected, LinkedIn is logged in (open linkedin.com/feed) and Facebook is logged in (open facebook.com). Facebook About pages and WhatsApp buttons are a key mobile source and often hide details from logged-out visitors. Reuse the existing logged-in profile.
- If any check fails: stop, tell the user exactly what to fix, and **wait for their reply**. Do not retry logins yourself (that risks account locks and is the user's action to take).
- Do not start research until access is confirmed or the user says to proceed without it. Record that choice in workings.md.

### 1. Baseline

Establish the actual company identity, baseline coverage, missing useful fields and available browser/tool/runtime access. Identify which native usage counters the host exposes now, so they can be read at the end. Keep a running count of searches and pages opened per phase as you go (`references/telemetry.md`); missing telemetry does not stop research.

### 2. Company, people and reachability search

Invoke `sales:account-research` (company and people) and `prospecting` (sources and enrichment) as skills, so their built-in structure applies. Invoke `anthropic-skills:deep-research` for material gaps. Run them as one coherent pass without duplicate reports or lookups.

Early in people research, before LinkedIn, run a general web search for each known owner's name together with the company name, and again with any group name. Press, association and award articles often name owners and directors that LinkedIn hides. Use only pages you open and can cite; an AI overview or search summary is never evidence.

Alongside the company brief, run an actual reachability search in this order:

1. Official site contact/about/team/footer pages, linked social profiles and useful official documents.
2. Targeted company/UEN/domain/name searches.
3. Public directories, member lists and marketplace listings.
4. Google Maps/Business Profile and the company's Facebook page (About, WhatsApp button).
5. Instagram and other business social pages.
6. `tel:`/`wa.me` links and JSON-LD in site code.
7. Own-site PDFs.
8. Any open datasets the lane's `lane.md` names.
9. Company/people LinkedIn results and accessible profile Contact info.

If extraction masks or omits contacts, inspect the normal visible page. Follow productive names, aliases and sources the search reveals.

### 2a. LinkedIn: search the way people search

- Start with short, likely keywords (the distinctive brand word, a trading-name or abbreviation variant, the industry word) to see many matches, then narrow. Never rely on full legal name plus UEN; LinkedIn pages rarely use them.
- Run company-page, people and employee searches this way.
- Chase every related party found anywhere in the research (directors, owners, officers, related or former entities, staff, former staff, suppliers and partners named in sources): open each profile and repeat the search from it, looking for the owner, manager, accounts or finance head, or compliance head.
- Record each party, its relation and whether the profile was read.
- To read a profile's contact details, open its Contact info overlay directly: the profile URL followed by `/overlay/contact-info/`. It is faster and more reliable than finding the link on the page.

### 2b. Decision-maker routes

- Look for owner/director and relevant finance/admin/management contacts.
- Work toward distinct useful emails, phones and LinkedIn identities, not a fixed count.
- Stop duplicate checks on a resolved field without stopping research on other people or routes.
- Run the key-person pass below before stopping.

### 2c. Key-person pass

Owners, directors, accounts or finance heads and compliance heads are the buyers and the route to the owner, so each named one deserves a full pass rather than whatever the company search happened to surface. For each, run:

1. Web searches for name + company and name + group, including Chinese or other-language name variants (cited pages only). Open every candidate profile the results link to. Reuse the step-2 owner searches; run only names not yet searched.
2. Their LinkedIn activity, posts and listed roles, including other companies they run.
3. Other social profiles (Facebook, Instagram, others).
4. Directories and association or member lists.
5. The company's own PDFs and tender or procurement documents, which often carry signatories' names, phones and emails.
6. An inferred email in the company's observed pattern, with the passive checks in step 3.

Record in workings.md which of these ran for each person and what each found, or why it was skipped.

### 2d. Sales Navigator lines

When `lane.md` says `sales_navigator: yes`, run the sales-navigator skill with the company and the lane's `linkedin_roles` instead of the 2a people searches. It returns each person's profile URL, role, seniority and Open Profile. Pick people under `linkedin_roles` and the LinkedIn bullet in `rules/sales-plan.md` Outreach compliance: Open Profile gets an open message, the most senior non-Open decision-maker one InMail, other non-Open people a connection note. Write one LinkedIn line per person in contacts.md: profile URL, role, seniority, Open yes/no, type (`inmail`, `open`, `note`).

### 3. Inferred emails

- Derive clearly labelled inferred candidates from sourced names and the company's working domain (the one with MX). A mailbox name seen at a dead or alternate domain is also tried on the working domain, noting the address it came from. Prefer an observed company convention; if none is observed, use up to three deduplicated, name-aware candidates. Do not exhaust permutations or invent identities.
- Check each without contacting anyone, within the policy's limits: syntax and role-account flag; MX lookup (no MX means reject); parked or dead domain; and a browser web search for the exact address and for other staff addresses at the domain.
- Label each one:
  - `published-exact`: found on a public page (with URL and date).
  - `pattern-supported-N`: N other staff addresses at that domain share the pattern; N=1 is weak.
  - `dns-valid-only`: the weakest usable label.
  - `rejected`.
- Never write "verified": none of these checks proves a mailbox reaches the person.
- Tag every contact published or inferred, and to the company or person it relates to.

### 3a. Whose number is it

- Search each Singapore mobile found in quotes in the browser (Claude in Chrome), never through a search tool or an AI summary, in three formats (shown for a 9-prefixed number; 8xxx numbers alike): `9xxx xxxx`, `9xxxxxxx` and `+65 9xxx xxxx`.
- Accept a hit only when the result page names a company or person and shows the number in context (catalogue and part numbers cause false hits).
- Label it published when it is on the company's own page or a directory; inferred when it appears only on a sister site, social post or video description. Note sister sites that share the number, and any unrelated company listed with it; these results set the number's place on the WhatsApp contacts list (`references/contacts-record.md`).
- Within the Contact research policy's spending limits, use company sites, directories and any open datasets the lane's `lane.md` names (join on UEN, company or telephone).
- RecordOwl phone pages are not an owner lookup. A number nobody publishes returns nothing; say so.

### 4. Merge into contacts.md

Merge all useful current findings into `lanes/<lane>/prospects/<prospect-slug>/contacts.md`. **Read `references/contacts-record.md` first** for the layout, per-contact fields and the Readiness section.

### 5. Record in workings.md

In the existing prospect `workings.md`, with a prominent link to contacts.md, record: dated method, meaningful rejected options, source/access failures, new versus reused findings, usage and review reasoning, and the Telemetry. **Read `references/telemetry.md`** for the fields. Create no new register or routine production report files.

### 6. Review

- Check source support, wrong-company/person matches, duplicate inflation, inferred/published labels and outdated statuses. Fix the current record. Re-check against `references/contacts-record.md`, including Readiness.
- Mark every source in the step-2 source order, and every key-person check, as run (with its result) or skipped (with the reason). "Not queried" without a reason is not a status: an unexplained gap cannot be told apart from an oversight.
- State the stopping basis. Say all free sources were checked only if every one is marked run; otherwise name the ones that were not. Never describe incomplete access as exhaustive coverage.
- At the end, read the host's native token and cost counters into the Telemetry (`references/telemetry.md`).
- If a platform or login limit leaves a material gap, report the actual limit and give a targeted, copyable prompt for the operator's other tools. Do not claim another tool necessarily has better access.

### 7. Return

- Return the contacts.md link, best available routes and their limitations, distinct useful additions (new routes separate from stronger evidence for an existing route), source gaps, review outcome and actual measured effort/cost where available.
- Make no invented savings, accuracy or exhaustive-coverage claim.
- Leave existing collateral and the collateral-prep skill untouched. Hand off route information for later collateral/deployment; do not execute those components.

### 8. Feedback handoff (every run except a chain run)

- Invoke `compound-engineering:ce-handoff` create at completion and save `lanes/<lane>/prospects/<prospect-slug>/contact-handoff.md`. Do not touch other handoff files.
- The report:
  - points to contacts.md and the workings Telemetry and review;
  - records completed versus unresolved scope, access failures, actual tools and methods, owner corrections, quality/rework and measurement coverage;
  - gives the agent's own improvement ideas, each with evidence, likely benefit, downside, quality risk and how to test it. Say so when no improvement is supported.
- These ideas are feedback, not instructions: they do not change this run's method, add a gate, pause for approval or send anything, and recommendations stay separate from owner-approved changes.
- After saving the handoff, read the step-8 usage from the host's counters and add it to the workings Telemetry as handoff/reporting usage, or mark it not available with the reason (`references/telemetry.md`).
- Verify the file exists; return its absolute path and a copyable ce-handoff resume command.
- Later owner feedback updates the same report in place, preserving what happened. It is a continuity snapshot, not a contact inventory or policy source.
