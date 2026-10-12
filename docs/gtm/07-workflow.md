# Go-to-market workflow: how a buyer is found, recorded and counted

Written 12 October 2026. This is the working routine for the Route B test in `docs/plans/2026-10-12-route-b-test-plan.md`. The reasoning is in `01` to `06` in this folder and in the presentation. Nothing here has been tested with a buyer.

## The path one company takes

1. **Found.** The company is on the list (from a job-portal advertisement for accounts staff), or arrived from the web page, or is one of the eight owners Letitia knows.
2. **Screened.** Remove agencies, existing clients and audit clients. Confirm there is at least one accounts staff member in place today. If the answer to "Who does your accounts today?" is "nobody until we hire", Route B is not offered.
3. **Contacted.** Only by a method the data protection answer allows, and only after that answer is in writing. Direct messages only if Eric said yes. The first question is "Who does your accounts today?", not an offer.
4. **Sales conversation.** A call or meeting with the owner or the person who decides on finance, in which the one-page offer and its price were shown. This is the unit the test counts. The first ten, in date order, count whatever their source. The eight owners in the fee test are not counted in the ten.
5. **Offer.** A paid first month at full price. Three levels are on the page. The eight owners in the fee test see only the S$2,500 level.
6. **Paid.** Money received. Only this shows a buyer.
7. **Second month.** Paid again. Only then is the route worth building. For Eric's fee, first evidence needs two clients who each pay S$2,000 or more for a second month, at least one not among the eight owners Letitia knows.

## What is recorded for every company

One row per company in the lead log (`docs/gtm/templates/lead-log-template.csv` is the empty header). The real log holds company and contact names, so it lives in `.local/` in this repository, which Git ignores. It is never committed, and never pasted into a pull request or a chat.

| Column | Meaning |
|---|---|
| date | Date of the latest change |
| company_ref | A short code, not the company name, so reports can be shared |
| source | `web page`, `direct message`, `known owner` or `practice question` |
| stage | `listed`, `screened`, `contacted`, `conversation`, `offered`, `paid month 1`, `paid month 2`, `lost` |
| contact_role | Owner, finance manager, other |
| offer_shown, price_level_shown | Whether the page was shown, and at which of the three levels |
| outcome | One plain line |
| money_received_sgd | Cash received, not promised |
| hours_by_level | Our hours to deliver, by staff level, once delivery starts |

The source column is what answers Eric's rule that leads come from digital marketing. Proposed rule: if it cannot be filled for a company, that company does not count towards the ten.

## Weekly rhythm (weeks 3 to 8)

- **Monday:** refresh the list from the job portal. Screen new rows. Contact the newly listed companies within days of their advertisement.
- **Midweek:** hold conversations. Update the log the same day.
- **Friday:** read the search advertising numbers (clicks, enquiries, conversations, money spent against the S$1,500). Optionally, write one line for Eric (the presentation promises only the week 8 report): companies contacted, conversations held, paid so far, spent so far.
- **Week 8:** the count against ten. Report it plainly, including "not complete".

## Rules that do not bend

- No contact before the data protection answer. No offer before the audit partner's, the insurer's and the registration answers, all in writing.
- No advertising money beyond S$1,500 without Eric.
- Nothing is called a client or a price a buyer pays until money has been received.
- Do not describe the service as an AI service or product. Automation is how the work gets done, not what is sold.
- Do not name or brand the service until Eric does.
- Nothing is sent from this repository's documents without the owner's yes: no email, no message, no advertisement published, no web page made live.

## What this workflow does not cover

The offer wording, the engagement letter and the web page copy. Those are units B4 and B5 of the plan, and they follow the audit partner's wording.

## Not yet reviewed

Written by one author and not checked by a second reviewer.
