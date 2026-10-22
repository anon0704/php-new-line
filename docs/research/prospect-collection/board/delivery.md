# Delivery memo: component 3, prospect collection

Delivery and compliance view. Not legal advice.

## Order of work
1. **Contractor lane first.** Its data is public, licensed for commercial use and already carries the company ID (UEN). Nothing blocks it.
2. **Job-portal lane second, and manual.** MyCareersFuture terms are unconfirmed, so no crawler. The runner pastes in ads by hand, and the agent does the identity, de-duplication and expiry.
3. Shared pieces (identity, evidence, ranking, control log) are built once, inside the contractor lane.

## "Done" for v1 (measurable)
- One lane runs end to end from a fresh download to a ranked list.
- Every company has one UEN-based identity, with zero duplicates in a 50-company spot check.
- Every row shows its source, date and licence line.
- Stale entries expire automatically at a fixed window.
- The control log (targeted, researched, reached, replied, meetings) is calculated, not typed.
- Output feeds components 1 and 2 unchanged.
- Human minutes per list are recorded.

## Scope
**In:** raw downloads kept, a small database for identity and status, a simple view, a visible points scorecard, refresh and expiry.
**Out:** a CRM, machine-learning scoring, a MyCareersFuture crawler, tender-award (GeBIZ) matching, sending anything, cross-lane "locking" of companies.

## Who decides
**Owner:** go or no-go at each gate, the scorecard weights, the expiry window, whether to engage a lawyer, written approval of every send.
**Agents:** research, plans, code, tests, running the lane, drafting reports.
Agents never send, buy or reply.

## Compliance checks before any outreach
1. **Do Not Call:** company-to-company contact on a business line is outside the rules, but only while the pitch stays about the business. Check sole-proprietor and director mobiles against the DNC register first.
2. **Spam Control Act:** every bulk email needs an unsubscribe line, with no harvested addresses. This was not researched and is unconfirmed.
3. **MyCareersFuture terms:** read them in a browser or ask WSG in writing. Until then, assume scraping is not allowed.
4. **Open data:** show the source and licence line on all lists, and never imply government endorsement. The licence gives no rights over personal data.
5. **Lawyer:** a Singapore PDPA lawyer reviews all of this before scaling past a trial.

## Stage-gate
| Gate | Pass when | Owner sign-off |
|---|---|---|
| 1. Brainstorm | Lane, scope and out-of-scope written down | yes |
| 2. Plan | Units small, each with a test and a "done" line | yes |
| 3. Build units | One commit per unit; local checks green | no (agent) |
| 4. Test on 1 prospect | Real company runs through, hand-checked, with minutes recorded | yes |
| 5. Accept | Every "done" measure above is met; limits named | yes |

Compliance items 1-4 must clear at gate 4, before any real contact.

## Unknowns to close
MyCareersFuture terms; the Spam Control Act; the latest DNC revision; how often the BCA file updates.
