---
title: First outreach email upgrade (collateral prep v3, contact discovery v2) - Plan
type: feat
date: 2026-10-26
artifact_contract: ce-unified-plan/v1
product_contract_source: ce-plan-bootstrap
execution: code
---

# First outreach email upgrade (collateral prep v3, contact discovery v2) - Plan

## Goal Capsule

- **Objective:** each prospect's named decision-makers each receive one well-made first email, with the image visible inside it, sent most senior first and stopped once the company replies.
- **Means:** a three-engine chain. Contact discovery lists who to email and at which address, collateral prep writes one email per listed contact, and outreach-send sends what the pack lists (KTD1, KTD2).
- **Authority:** the owner's decisions in Key Decisions, then `AGENTS.md`, then `docs/architecture.md` (Organising principles), then this plan.
- **Stop conditions:** stop and ask the owner when a change would put lane-specific content in a general skill or rule, would make one engine do another's job, or would change sending files that the outreach-send sessions own.
- **Execution profile:** `ce-work`, one unit per commit. Every skill change is tested through skill-creator. Each review round fixes blockers only, with two standing independent reviewers (R17), then one simplification pass.
- **Finish and ship:** this branch carries U1–U7. The outreach-send sessions build U8. U9 runs in the workspace after merge.

---

## Product Contract

### Summary

Collateral prep moves to version 3. It writes the first outreach email to new guidelines, one email per contact that contact discovery lists, each with its own inline image. Contact discovery moves to version 2. It ranks named contacts most senior first and reuses a known mailbox name on the company's working domain. The sending changes are specified here for the outreach-send sessions to build.

### Problem Frame

The owner reviewed the 15 current first emails. The ask was weak, the subjects were long and inconsistent, the openers were abrupt, and each email carried an unsubscribe line. The emails had no image and no PDF. Every pack wrote one email to one address, although several named people were often found. A guessable address was also missed: contact discovery builds guesses from a person's name and a single "company domain" (`.claude/skills/contact-discovery/SKILL.md` step 3), so ivy@soonly.sg was never tried as ivy@soonly.com.sg. Collateral prep also runs contact discovery's search itself (`.claude/skills/collateral-prep/SKILL.md` step 3), which blurs who owns contacts.

### Requirements

**Contact discovery: who, and at which address**

- R1. `contacts.md` holds one email-contacts list of at most two people in seniority order: owner or director first, then the finance head, then others. Each named person has a single best address with its existing label.
- R2. When a person's mailbox name is known on a dead or alternate domain, the same name is tried on the company's working domain, using only the free checks the sales plan allows (MX, parked-domain and web search; no SMTP probes or paid verifiers).
- R3. A generic company inbox is listed only when no named person has an address. The list holds each address once.
- R4. The contacts record no longer asks for unsubscribe wording.

**Collateral prep: what the email says and shows**

- R5. Collateral prep reads every channel's routes and readiness from `contacts.md` and runs no contact search of its own. Without `contacts.md`, it stops and points to contact discovery.
- R6. Collateral prep writes one email per listed email contact: Email 1 to the most senior, Email 2 to the next, worded differently. With one listed contact, it writes Email 1 only.
- R7. The first email follows guidelines held in `rules/messaging.md` (First outreach email):
  - a subject of 3–6 words, under about 40 characters, that names the company and their work, with no "AI" or "free";
  - a first-person "I noticed…" opener;
  - up to 3 bullets for what we do;
  - about 120 words;
  - the ask: "Would a no-charge 30-minute review of your accounting processes, with suggestions on which AI automations would help, be worth a look?"
  - no attachment besides the image. Where a lane has a PDF, its `lane.md` says the email offers it.
- R8. Owner firm directives, written as rules: no unsubscribe line, never CC, and no placeholders.
- R9. Each email carries one inline image built on the lane's email angle, not the WhatsApp angle. Email 2 reuses Email 1's angle and image, worded for its own reader.
- R10. The pack check confirms each email meets R6–R9 and names its recipient and image in the 1 → 4 form (KTD2).

**Sending (built by the outreach-send sessions)**

- R11. Each email goes to its listed contact in the pack's order, never two emails to one address.
- R12. Email 2 goes the lane's `follow_up_days` after Email 1's logged send, and only if Email 1 was logged as sent.
- R13. Email 2 is cancelled, using no cap, when the company's status has moved past `sent` or its address is no longer in `contacts.md` at send time.
- R14. The image shows inline. This is already merged (PR anon0704/php-new-line#41) and needs no change here.

**Configuration and process**

- R15. Each lane's `lane.md` sets `follow_up_days`. Both lanes start at 3.
- R16. General skills and `rules/` hold nothing lane-specific. Lane angles, items and timing live only in each `lane.md`.
- R17. `AGENTS.md` requires two independent reviewers on every engine change. One checks that lane-specific content sits only in `lane.md`. The other checks that each engine stays within its own job.
- R18. Building starts with a current-state audit of the versions being changed (Current state below).
- R19. The skills and the implementation plan record collateral prep version 3 and contact discovery version 2.
- R20. After merge, the 15 current packs get contact discovery v2 and then new emails, including the 10 bca email images.

### Key Decisions

- **One inline image per email, built on the email angle.** Governs R9. (session-settled: user-directed — chosen over reusing the WhatsApp image: the bca lane rotates angles, so its email and WhatsApp images differ)
- **No PDF on email 1.** Governs R7, U4. (session-settled: user-directed — chosen over attaching the PDF to every email: the image is enough of a visual, and the PDF repeated it)
- **The 30-minute review ask, as a yes/no question.** Governs R7. (session-settled: user-directed — chosen over a call or time-slot ask)
- **No unsubscribe line.** Governs R8. (session-settled: user-directed — chosen over keeping it: the daily cap of 27 keeps sends under the Spam Control Act bulk thresholds)
- **Bullets in the E-Teng/E3 style.** Governs R7. (session-settled: user-directed — chosen over prose paragraphs)
- **Most senior first, the next person a lane-set number of days later, never CC, cancelled on a reply.** Governs R6, R11–R13. (session-settled: user-directed — chosen over one email with CC or a watcher waiting for no reply: a fixed queue is controlled, recorded and never forgotten)
- **The follow-up gap is a lane setting.** Governs R12, R15. (session-settled: user-directed — chosen over a general rule: timing differs by lane)
- **At most 2 people per company.** Governs R1, R6. (session-settled: user-approved — chosen over emailing everyone named)
- **A known mailbox name is tried on the working domain, free checks only.** Governs R2. (session-settled: user-directed — chosen over name-only guessing on one domain)
- **Sales content is written as guidelines; only firm directives are rules, and only in the first-email wording.** Governs R7, R8. (session-settled: user-approved — chosen over relabelling all of `rules/messaging.md`)
- **Chain order: contact discovery, then collateral prep, then sending.** Governs R5. (session-settled: user-directed — chosen over collateral prep searching contacts itself)
- **The sending changes go to the outreach-send sessions.** Governs R11–R13. (session-settled: user-directed — chosen over building them here: those sessions own the sender and are testing inline images)
- **Standing lane-vs-general and engine-boundary reviewers, written into `AGENTS.md`.** Governs R17. (session-settled: user-directed — chosen over a per-plan instruction)
- **Contact discovery v2 runs on the 15 packs before their emails are rewritten.** Governs R20. (session-settled: user-approved — chosen over rewriting from the old single contact)

### Scope Boundaries

- Follow-up emails to the same person are component 6.
- Bounce handling and reply detection do not exist. Replies are recorded on the owner's word (Risks).
- The job-portal application layout stays deferred (engine implementation plan, component 8).

#### Deferred to Follow-Up Work

- Relabelling the rest of `rules/messaging.md` as guidelines.
- Raising the daily cap of 27, which would also reopen the no-unsubscribe decision.

---

## Planning Contract

### Current state (audit, 26 Oct 2026)

| Engine | Today | Gap to close |
|---|---|---|
| Collateral prep v2 | Version only in the skill description (`SKILL.md:3`). Step 3 runs contact discovery's step 2 (`SKILL.md:45`). The pack check covers the WhatsApp and one image only (`SKILL.md:97`). Its evals are WhatsApp-only, and the fixture has no `contacts.md` (`evals/make-fixture.ps1`) | R5, R6, R9, R10, R19 |
| Contact discovery v1 | Step 3 builds guesses from names and "the company domain" only (`SKILL.md:94-104`). It has no seniority order and no evals. `references/contacts-record.md:44` asks for unsubscribe wording | R1–R4, R19 |
| Outreach-send v1 | One email per prospect: the log, queue and guard key on prospect plus channel (`SendLog.psm1:59-63`, `:149-150`; `SendQueue.psm1:71`). There is no not-before date and no status check (`SendQueue.psm1:21`, `:109-148`). The recipient must appear in `contacts.md` (`SendLog.psm1:138-143`). The inline image follows the signature (`Send-Email.psm1:33-60`) | R11–R13 (U8) |
| Architecture | The 1 → 4 handoff has "Message N" headings for multi-message items but no multi-email form. There is no 2 → 1 handoff (`docs/architecture.md` Handoffs) | KTD2 |
| Workspace | `messaging.md:117` has no email guidelines. `:134` says one shared image serves email and WhatsApp. `:205` gives 100 words as a starting point. `sales-plan.md:72` requires unsubscribe for bulk cold email. Neither lane sets send timing | R7, R9, R15 |

### Key Technical Decisions

- KTD1. **Contacts list shape.** `contacts.md` gains one ordered "Email contacts" list. Each line gives the person, their role, the best address and its label. The best address is the highest label on the existing scale (published-exact, then pattern-supported, then dns-valid-only; rejected never). A reused mailbox name gets no new label: it is checked and labelled like any other guess, with the source address noted.
- KTD2. **Handoff form.** The 1 → 4 handoff extends the "Message N" pattern. A pack's email item puts each email under its own heading, "Email 1" and "Email 2" in send order, naming its recipient, subject and image. A new 2 → 1 row records that collateral prep reads `contacts.md`. The outreach-send sessions mirror the WhatsApp file pattern for the outbox (`email.txt`, `email-2.txt`).
- KTD3. **Lane setting.** `follow_up_days: N` is a top-level `lane.md` line, read the way `send_schedule` is read (`SendLog.psm1`, `docs/setup.md`).
- KTD4. **Cancelling Email 2.** Outreach-send checks the company's status and the address when Email 2 is due, not when it is queued. A stop holds queued Email 2s. On resume, an overdue Email 2 goes out under the normal cap. Before the day's Email 2s, outreach-send asks the owner whether any Email 1 has had a reply. A reply the owner reports is passed to the prospect engine to record. Outreach-send never writes the status, and the R13 check then cancels Email 2.
- KTD5. **The cap is unchanged.** An Email 2 counts toward the cap of 27 and waits for the next day with free cap. No priority rule is added.
- KTD6. **The email's unsubscribe position.** `sales-plan.md:72` records that first emails carry no unsubscribe while the cap keeps sends under the bulk thresholds, matching the WhatsApp reasoning.
- KTD7. **Version labels.** They live where they live now: each skill's description and the component rows of `docs/plans/engine-implementation-plan.md`.

### High-Level Technical Design

```mermaid
flowchart TB
  P[Prospect engine: prospect folder] --> C[Contact discovery v2: contacts.md, email contacts most senior first]
  C --> K[Collateral prep v3: Email 1 and Email 2, each with its own image]
  L[lane.md: angles, items, follow_up_days] --> K
  L --> S
  K --> S[Outreach-send: Email 1 within the cap]
  S --> W{follow_up_days later: Email 1 logged sent, status still sent, address still listed?}
  W -->|yes| E2[Send Email 2]
  W -->|no| X[Cancel Email 2, log the reason, no cap used]
```

### Risks

| Risk | Handling |
|---|---|
| A reply arrives after Email 2 has gone | No reply detection exists. The agent asks the owner before the day's Email 2s (KTD4) |
| A guessed address bounces | Bounces are not read, so a bounced Email 1 still releases Email 2. Accepted limit |
| Email 2s use cap that first emails would have used | Accepted under KTD5. Revisit with real volumes |
| Outreach-send sessions edit the same files | This branch changes no `scripts/outreach-send/` or outreach-send skill files. U8 is theirs |

---

## Implementation Units

### U1. Re-check the current-state audit

- **Goal:** confirm the Current state table still holds on main before any change, since outreach-send sessions are active.
- **Requirements:** R18.
- **Dependencies:** none.
- **Files:** none changed. Reads the paths in Current state.
- **Approach:** fetch main and recheck each cited line. Update the table in this plan if anything moved.
- **Test expectation:** none — this is a read-only check.
- **Verification:** every row's citation matches main, or the table is corrected.

### U2. Contact discovery v2

- **Goal:** rank email contacts and reuse a known mailbox name on the working domain.
- **Requirements:** R1–R4, R19; KTD1.
- **Dependencies:** U1.
- **Files:** `.claude/skills/contact-discovery/SKILL.md`, `.claude/skills/contact-discovery/references/contacts-record.md`, `.claude/skills/contact-discovery/references/telemetry.md`, `.claude/skills/contact-discovery/evals/` (new, mirroring the collateral-prep eval layout).
- **Approach:**
  1. In step 3, add the reused-name candidate on the working domain, within the existing free checks.
  2. Add the ordered email-contacts list (at most two people) to the record, holding each address once.
  3. Replace the unsubscribe wording at `contacts-record.md:44`.
  4. Move the description to version 2 and update the telemetry phase list if a step changes.
- **Patterns to follow:** `.claude/skills/collateral-prep/evals/` (`case.yaml`, `prompt.md`, `graders/`).
- **Test scenarios (skill-creator evals):**
  - Given a director and a finance manager with addresses, the list puts the director first and the finance manager second.
  - Given ivy@ on a domain with no MX and a working sibling domain, the record lists ivy@ on the working domain with an existing label and notes its source.
  - Given only an info@ inbox and no named person, the list holds the inbox alone.
  - Given two people resolving to the same address, the address appears once.
  - Given three named people with addresses, the list holds the two most senior.
  - The record still holds the phone, WhatsApp and LinkedIn routes, and contains no unsubscribe wording.
- **Verification:** skill-creator evals pass, and the two independent reviewers find no blocker.

### U3. Architecture handoffs

- **Goal:** state the chain and the multi-email form once.
- **Requirements:** R5, R6, R10, R11; KTD2.
- **Dependencies:** U1.
- **Files:** `docs/architecture.md`.
- **Approach:**
  1. Add a 2 → 1 row: collateral prep reads every channel's routes and readiness from `contacts.md`.
  2. Extend 1 → 4 with the Email 1 / Email 2 form, and say that Email 2 waits the lane's `follow_up_days`.
- **Test expectation:** none — documentation. The pack check in U5 tests against it.
- **Verification:** the email form appears only in `docs/architecture.md`.

### U4. Workspace rules and lane settings (outside git)

- **Goal:** put the email guidelines and the lane timing in their single homes.
- **Requirements:** R7–R9, R15, R16; KTD3, KTD6.
- **Dependencies:** U1.
- **Files:** `rules/messaging.md` (First outreach email row and the image line at `:134`), `rules/sales-plan.md` (`:72`), `lanes/bca-contractors/lane.md`, `lanes/job-portals/lane.md`. All are workspace files.
- **Approach:**
  1. Rewrite the First outreach email row as guidelines (R7), with the firm directives (R8) marked as rules.
  2. Replace the shared-image line with R9.
  3. Make sure the 100-word figure at `:205` does not conflict with about 120 words for email.
  4. Record KTD6 in the sales plan.
  5. Add `follow_up_days: 3` to both lanes.
  6. In the job-portals lane, say the first email offers the proposal PDF.
- **Test expectation:** none — workspace rules. The U5 evals read them.
- **Verification:** each rule appears in one place, and no lane name appears in `rules/`.

### U5. Collateral prep v3

- **Goal:** write one email per listed contact from `contacts.md`, each with its own image, and check it.
- **Requirements:** R5, R6, R9, R10, R19.
- **Dependencies:** U2, U3, U4.
- **Files:** `.claude/skills/collateral-prep/SKILL.md`, `.claude/skills/collateral-prep/evals/make-fixture.ps1`, new cases under `.claude/skills/collateral-prep/evals/`.
- **Approach:**
  1. Replace step 3's contact search with reading every route from `contacts.md`, stopping when it is absent.
  2. Have step 5 brief Email 1 and Email 2 and one email image (R9).
  3. Extend the step 7 pack check to the emails, using the 1 → 4 form.
  4. Move the description to version 3.
  5. Extend the fixture with `contacts.md` and email sections.
- **Test scenarios (skill-creator evals):**
  - Given two listed contacts, the pack holds Email 1 to the most senior and Email 2 to the next. Each names its recipient and image, and they are worded differently.
  - Given one listed contact, the pack holds Email 1 only, and the pack check passes.
  - Given no `contacts.md`, the skill stops and points to contact discovery, without searching for contacts.
  - Given an email with an unsubscribe line or a placeholder, the pack check fails it.
  - Given a bca prospect, both emails carry one image showing the email angle from the lane's rotation, not the WhatsApp angle.
  - Given a listed WhatsApp mobile in `contacts.md`, the WhatsApp draft uses it.
  - Existing WhatsApp eval cases still pass.
- **Verification:** skill-creator evals pass, and the two independent reviewers find no blocker.

### U6. Standing reviewer rule

- **Goal:** make the lane-vs-general and engine-boundary review a standing repository rule.
- **Requirements:** R17.
- **Dependencies:** none.
- **Files:** `AGENTS.md` (Repository-specific constraints).
- **Approach:** one line beside the lane rule.
- **Test expectation:** none — repository rule.
- **Verification:** the line is present, and `CLAUDE.md` is unchanged.

### U7. Implementation plan rows

- **Goal:** record the new versions and the settled chain order.
- **Requirements:** R19.
- **Dependencies:** U2, U5.
- **Files:** `docs/plans/engine-implementation-plan.md`.
- **Approach:** update the component 1 and 2 rows. Replace the open chain-order question with the decision, pointing to this plan.
- **Test expectation:** none — documentation.
- **Verification:** the rows name version 3 and version 2, and no stale chain-order question remains.

### U8. Per-contact email sending (built by the outreach-send sessions)

- **Goal:** send what U5's packs list.
- **Requirements:** R11–R13; KTD2–KTD5.
- **Dependencies:** U3 merged.
- **Files:** `scripts/outreach-send/SendLog.psm1`, `scripts/outreach-send/SendQueue.psm1`, `scripts/outreach-send/Send-Email.psm1`, `.claude/skills/outreach-send/SKILL.md`, `tests/send-log.tests.ps1`, `tests/send-queue.tests.ps1`, `tests/send-email.tests.ps1`.
- **Approach:** handed over as a note to the outreach-send sessions. Not built on this branch.
- **Test scenarios (for that session):**
  - Email 1 and Email 2 to different addresses both send, and each counts toward the cap.
  - Email 2 is refused when it has the same address as Email 1.
  - Email 2 is not due before `follow_up_days` after Email 1's logged send.
  - Email 2 does not queue when Email 1 is unknown or failed.
  - Email 2 is cancelled, using no cap and logged with its reason, when the status is past `sent` or its address has left `contacts.md`.
  - A stop holds Email 2. On resume, an overdue Email 2 sends under the cap.
- **Verification:** those tests pass on that session's branch.

### U9. Apply to the 15 current packs (workspace, after merge)

- **Goal:** bring the 15 pack-ready prospects to the new email.
- **Requirements:** R20.
- **Dependencies:** U2–U5 merged.
- **Files:** each prospect's folder in the workspace.
- **Approach:**
  1. Run contact discovery v2 on each prospect, then collateral prep v3's email step, including the 10 bca email images.
  2. If no email address is found, the pack has no email. It does not fall back to the old single email.
  3. The parent session sets statuses one at a time.
  4. Briefs forbid printing settings values.
  5. Nothing is sent before U8 merges.
- **Test expectation:** none — this applies the reviewed method. The pack check is the gate.
- **Verification:** each pack passes the v3 pack check, and the owner reviews the emails and images.

---

## Verification Contract

| Gate | Applies to | Done signal |
|---|---|---|
| skill-creator evals | U2, U5 | New and existing cases pass |
| Independent reviewers (engine boundary; lane vs general) | Every review round | No blocker. Each round fixes blockers only |
| Simplification pass | After the last review round | Nothing added that a blocker did not need |
| Local CI (`Invoke-LocalCI.ps1`) | Before push and merge | Green record for the merged commit |
| Owner review | U9 | The owner approves the rewritten emails and images |

## Definition of Done

- U1–U7 are merged with green local CI, skill-creator passes and clean independent reviews.
- U8 is handed to the outreach-send sessions with its test scenarios.
- U9 is complete, with the owner's review.
- No lane-specific text is in a general skill or rule, and no abandoned drafts remain in the diff.
