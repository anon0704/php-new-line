# Kano table, five offers scored, and a pre-mortem on the top two

> **Correction, 6 October 2026, after review.** Two readings in this working paper were found to be wrong and are corrected in `docs/eric/03-research-report.md`, which is the later reading. (1) The figure of S$1,600 to S$2,550 a month from Penbrothers is the salary of an accounting worker in the Philippines, from a salary guide written for small companies. It is not a seat price and not a price paid by accounting practices; the provider's fee is not published. No evidence was found of what a Singapore practice pays for extra staff. (2) Synergy Accounting's page says its buyers are owner-run companies of 5 to 50 staff "whose owner is still the finance department". It stands in for a hire not yet made; it does not replace a client's existing accounts staff. Scores, rankings and recommendations in this paper that rest on either reading should not be relied on.

Date: 2026-10-06. Written for the owner and Eric. Sixth document in `docs/gtm/`. Nothing here has been tested with a buyer.

The line has no name yet, on purpose. It is called "the new line" here.

## How this was produced

- Two skills were run with the Skill tool, in this order: `prioritization-frameworks`, then `pre-mortem`. Both loaded and their methods were followed. Where a skill wanted to write a log row to `/context/skill-sessions.md`, or to ask the owner a question, the brief's rules applied: the row is in Appendix A of this file, and the answer was taken from the brief and the files and is marked **assumed from session context**.
- Neither skill found a brain file (`/foundation/brain.md`) or a guardrail file (`/context/meta-patterns.md`). Both skills say they run without them, with less calibration. The context came from `docs/research/*`, `docs/brainstorms/*`, `.agents/product-marketing.md` and `docs/gtm/01` to `03`. No guardrail was applied.
- **No new web research was done in this run.** Every figure is carried from those files, with the source link they gave. The one new fact was supplied with the task: Synergy Accounting (https://synergyaccounting.sg/) sells "AI agents plus a named accountant" to owner-run companies at S$490, S$1,190 and S$2,490 a month, the top tier called Fractional Finance Team and pitched as costing "less than an accounts executive".
- **Simulated views.** The owner is asleep, so where the skills call for participants or votes, the views of four people were reasoned through: the partner who set the fee target, the business developer who must sell it, the senior accountant who would deliver it, and a sceptical buyer. These are **simulated views, not real ones.** They are built from what the brief and files record each person as saying or needing. Nobody has been asked.
- Evidence labels: **Sourced** means a figure read on a company's or official body's own page in an earlier file. **Inferred** means reasoned from sourced facts. **Guess** means no evidence; the classification or score is this document's opinion. **Computed** means arithmetic, with the working shown.

## The short version

1. **The Kano table (Part 1).** Twenty-eight features were classified. The basic features every buyer expects are the ones the S$75 to S$550 market already bundles: accurate books, on-time filings, GST, payroll for ten, a chartered accountant on the file, a named person, a fast reply, and a published price. The features a buyer pays more for, at the point where fees reach S$2,000 to S$3,000, are three things only: more transactions, a cash forecast, and senior time. Senior time in that price band is sold as advice, which Eric will not sell. Everything the earlier work proposed that is not advice (a findings letter, an exceptions list, a one-page owner report, a handover file, cover for an empty seat) is a guess at "delighter" or "indifferent". No competitor sells any of them, and nobody has said they would pay.
2. **The weighted matrix (Part 2).** Five offers, seven criteria taken from the brief's fixed points. Ranked: (e) back office for other small practices 6.85 out of 10; (d) a chartered accountant behind the client's team 5.80; (c) seat cover 5.60; (b) a Synergy-style ladder 5.40; (a) the monthly transaction review 4.60. (e) is first under every weighting tried. Second place is not stable: (d), (c) and (b) each take it under some weighting. The scores are this document's desk opinion and none is based on buyer evidence.
3. **The monthly transaction review ranks last as an offer.** It fails on fee, on findability and on copying. It stays useful as the engine inside (d) and (e). This agrees with `03-positioning-angles.md`.
4. **(b) is dominated.** Synergy already sells it, with the salary comparison in its own copy, and it replaces the client's staff, which breaks a fixed point.
5. **The pre-mortem (Part 3)** was run on (e) and (d), imagining October 2027 with each short of S$120,000 a year. The most likely and most damaging cause for both is the same kind: the buyer will not hand over, or will not pay. For (e) it is "a practice will not give its client ledgers to a rival". For (d) it is "no owner feels the lack, so nobody buys". Both also rest on one unmeasured number, the senior hours a client takes.
6. **Recommendation:** conditional go for both, as a paid demand test only and not a launch, on the conditions in Part 3. One measurement serves both: the hours and cost of running the routine on the firm's own ledgers in weeks 1 and 2.

## Part 1. Kano table of features (skill: `prioritization-frameworks`)

### Skill gates, run first

- **Framework fit.** The skill's selection table says: launch messaging hierarchy, use Kano; multi-criteria with competing stakeholders, use the weighted decision matrix. Both were asked for and both fit.
- **A real Kano study asks buyers two questions per feature** (how would you feel if it were there, how would you feel if it were not) and counts the answers. No buyer was asked. Every class below is therefore a desk classification, and it says so in the last column.
- **The rule used to classify.** If a competitor includes a feature at its lowest-priced tier, it is a **must-have** at that price: its absence loses the sale and nobody pays extra for it. If competitors include it only at higher tiers, or charge extra for it, it is **performance**: more is better, and buyers compare and pay for it. If no competitor sells it and buyers could plausibly like it, it is a **delighter**, and that is always a guess until a buyer says so. **Indifferent** means a buyer would not pay more or less. **Reverse** means a buyer would be put off by it.
- **Whose feelings.** The buyer is the owner of a locally owned, owner-run company with S$1m to S$10m revenue (the working assumption in `03`). Rows 25 to 28 are classified from the viewpoint of a small practice buying back-office capacity, which is offer (e)'s buyer. Those four are guesses from the hypothesis cards in `01`.

### The table

| # | Feature | Class | Evidence the class rests on | Strength |
|---|---|---|---|---|
| 1 | Books kept accurately and up to date each month | Must-have | Every provider bundles it from the lowest tier: Osome Operate from S$75 "unlimited bookkeeping" (https://osome.com/sg/accounting-services-singapore/), Counto from S$100 "unlimited transactions" (https://counto.sg/accounting-for-small-business/), Sleek from S$75 (https://sleek.com/sg/resources/small-business-accounting-services-cost-in-singapore/). Nobody pays more for it | Sourced |
| 2 | Statutory filings on time (annual return, corporate tax) | Must-have | Osome Operate S$75 "basic tax filing"; Counto S$100 "tax filing"; Timcole from S$214 "all-inclusive accounting and tax" (https://timcole.com.sg/fees-summary/) | Sourced |
| 3 | GST return filed each quarter | Must-have | Synergy's S$2,490 tier lists "quarterly GST filing" (https://synergyaccounting.sg/). Bundled in the guide prices for small companies (`02-alternatives-and-market.md`) | Sourced for Synergy. Inferred for the others |
| 4 | Payroll for up to about ten staff | Must-have at S$250 and above | Sleek Accounting Premium S$250 "payroll" (summary only); Counto Virtual CFO S$550 "payroll for 10 employees" (https://counto.sg/cfo-services/); Synergy S$1,190 and S$2,490 "payroll to 10" | Sourced, one summary |
| 5 | A chartered accountant on the file | Must-have | Counto's S$100 plan includes a quarterly review with a chartered accountant; Synergy puts a named accountant on every tier | Sourced |
| 6 | A basic monthly management report | Must-have | Counto S$100 "monthly management reports"; Synergy Growth S$1,190 "monthly management accounts" | Sourced |
| 7 | Fast replies to the client's questions | Must-have | Absence causes the complaints. Sleek's reviews (4.3 from about 3,800, https://nz.trustpilot.com/review/sleek.com): slow replies, service "falling away after sign-up". Presence earns little praise, absence earns anger, which is the must-have pattern | Inferred |
| 8 | Company secretary services bundled | Must-have in bundles | Counto Virtual CFO S$550 "company secretary for 10 shareholders"; Osome and Sleek bundle it. It is the firm's own core business | Sourced |
| 9 | A chat or video channel to the accountant | Must-have at S$227 and above | Osome Scale S$227 "unlimited video consultations" (https://osome.com/sg/accounting-services-singapore/); Counto S$550 "a chat channel" | Sourced |
| 10 | Price published on the page | Must-have | Every provider profiled publishes a price. Buyers compare, and a hidden price is read as a high one. Not tested | Inferred |
| 11 | Higher transaction volume (about 500 against about 200 a month) | Performance | Synergy's tiers step up by volume: Growth S$1,190 "about 200 transactions", Fractional Finance Team S$2,490 "about 500" (https://synergyaccounting.sg/). More costs more | Sourced |
| 12 | Cash-flow forecast | Performance | In Synergy's S$2,490 tier. Counto: forecasting "costs extra" (https://counto.sg/cfo-services/). Part-time CFOs at S$2,000 to S$8,000 sell it as the core (https://growwthpartners.com/part-time-cfo) | Sourced |
| 13 | Senior accountant time for the owner (quarterly or monthly session) | Performance | Synergy "quarterly CFO sessions"; Counto S$550 "monthly strategy sessions"; Abacus S$2,000 to S$3,500 under S$5m revenue (https://abacuscorp.sg/full-time-vs-outsourced-cfo-cost-singapore/). This is the main thing the S$2,000 to S$3,500 band pays for. **It is advice.** The brief says Eric will not sell it | Sourced |
| 14 | A named accountant who stays | Performance | Sleek's reviews praise named accountants; Synergy sells "a named accountant" at every tier. Buyers value it and complain when it fails. Whether they pay more for it is not shown | Sourced for the selling, inferred for the payment |
| 15 | Automation used behind the scenes (matching, chasing, drafting) | Indifferent | Every provider says AI; it "no longer sets anyone apart" and nothing shows it raises a price (`docs/research/2026-10-06-industry-analysis.md`, conclusion 3). The buyer cares about the result | Sourced |
| 16 | "AI" named in the pitch, with an owner of about 50 as the buyer | Reverse | The brief says "not positioned as an AI company". The only age evidence found: older owners are far less comfortable with AI than younger ones (a United States survey, in the 5 October file). Singapore age data was not found | Guess |
| 17 | A signed findings report (agreed-upon procedures), no assurance given | Indifferent | No provider sells it; "a gap or an absence of demand" and nobody can say which (06 October file). Words such as check, verify or audit cannot be used. Could be a delighter for an owner who has had a loss. No owner has been asked | Guess |
| 18 | Monthly exceptions list sent first to the client's own accounts person | Delighter | Nobody sells it. It exists to meet the fixed point that the line helps the client's staff, and the accounts-person persona is a hypothesis (`01`, card 2) | Guess |
| 19 | One-page monthly summary to the owner: what was done, what is open, who has it | Delighter | Nobody sells it as a standalone product. Synergy and Counto give management accounts, which is a different thing. No buyer has said they want one page | Guess |
| 20 | A handover file kept current so a new hire can start from it | Delighter | Nobody found sells it. The cost of a gap is real: an agency fee of S$7,200 to S$12,000 on a S$4,000-a-month hire (Computed, `02`). Whether owners value the file is not known | Guess |
| 21 | Cover for an empty accounts seat until the replacement starts | Performance, but only at the moment of a resignation; indifferent otherwise | Anchored to a salary: about S$4,100 to S$5,300 a month loaded (Computed, `02`) plus an agency fee. A temp is estimated at S$6,000 to S$10,500 (Estimate, no agency quote found). Nobody was found selling a bridge. Harvest Accounting offers to place a team member two to four days a week (https://www.harvestaccounting.com.sg/outsourced-accounting-singapore) | Inferred |
| 22 | Help finding the replacement (the firm's employment agency licence) | Delighter | Agency fees run 15 to 25 per cent of a year's pay (https://jte.com.sg/blog/recruitment-agency-cost-singapore/). No accounting firm was found that pairs the two. Whether it matters to an owner is not known | Guess |
| 23 | Replaces the client's own accounts staff | Reverse for this line | Synergy sells it ("without the headcount"), so some owners pay for it. But the brief rules it out, and the accounts person, who is the daily user, would block it (`01`, persona card 2) | Inferred |
| 24 | Fraud detection promised | Reverse | The fraud examiners' data: tips caught 48 per cent of frauds and automated monitoring about 2 per cent (https://www.acfe.com/-/media/files/acfe/pdfs/rttn/2024/2024-report-to-the-nations.pdf). The reporting standard forbids selling it as a check or assurance. It also casts the clerk as the suspect | Sourced |
| 25 | A twelve-month lock-in contract | Reverse | No evidence either way. Platforms sell month to month at S$75. A lock-in is the first thing a cautious buyer pushes back on | Guess |
| 26 | Written data schedule, read-only access, access removed on exit (practice buyer) | Must-have | The compliance partner "blocks on anything not in writing" (`01`, persona card 3). Cannot be sold, only supplied | Guess, from hypothesis cards |
| 27 | A contract that bars approaching the practice's clients, and says who owns the service (practice buyer) | Must-have | The expected kill pattern: "you are a competitor and you will see my client list" (`01`). Its absence loses the sale | Guess, from hypothesis cards |
| 28 | Knows Singapore filing rules and the corporate service providers law (practice buyer) | Must-have | The firm's difference from an offshore seat (`01`, card 1: offshore staff "do not know Singapore filing rules"). A seat that gets this wrong is worthless. Offshore price ranges: https://penbrothers.com/blog/why-singaporean-smes-should-offshore-accounting-in-the-philippines/ | Guess |

### What separates basic from value-added

**Basic: the floor every buyer expects. Rows 1 to 10.** Accurate books, filings, GST, payroll for ten, a chartered accountant on the file, a monthly report, a fast reply, a chat channel, company secretary, a published price. The S$75 to S$550 market sells all of it. A buyer comparing offers assumes it. A new line that does not supply it, or does not sit visibly on top of someone who does, loses the sale. None of it can carry a premium.

**Value-added: what a buyer pays more for. Rows 11 to 14, and at the moment of a resignation, row 21.** In the evidence, what moves a fee from S$550 to S$2,490 is more transactions, a cash forecast, and senior time. The first two are bookkeeping scale and reporting, which Synergy sells. The third is advice, which Eric will not.

**Plausible delighters, all guesses: rows 17 to 20 and 22.** Everything the earlier work proposed that is not advice sits here or in "indifferent". No competitor sells any of it. A delighter is the class that keeps a client and cannot be the product on its own, because nobody searches for it.

**What this means for the offers, in plain terms.**
- Any offer sold at S$2,000 to S$3,000 to a buyer who also sees Synergy's S$2,490 is compared with a package that already includes every must-have, plus a forecast, plus a named accountant, plus quarterly CFO sessions. An offer that sits on top of the client's own accounts team ((d)) has to be justified as an addition to a salary, not a substitute for one. The earlier work flagged the same weakness: a fee on top of staff looks like paying twice (`02`, status quo).
- The offers with a sourced anchor in Eric's range are the ones tied to a person's cost: seat cover ((c)) and a seat bought by a practice ((e)).

## Part 2. Five offers in a weighted decision matrix (skill: `prioritization-frameworks`)

### Intake, answered from session context (assumed)

| Question | Answer, assumed from session context |
|---|---|
| What is being decided | Which of five candidate offers to put into a paid demand test, and in what order |
| How many | Five |
| What signals exist | Desk research only. Prices read on competitors' pages. No buyer, win or loss, or usage data. The firm's own delivery hours are unmeasured |
| Timeline | A decision for the owner's morning, and a test inside about ninety days (`01`, 90-day plan) |
| Audience | The owner, then Eric and Letitia. Letitia has to defend it |

### The seven criteria and the weights

The criteria are the brief's fixed points. The weights add to 100.

| Criterion | Weight | Why this weight |
|---|---|---|
| 1. Reaches S$2,000 to S$3,000 a month per client | 20 | Eric's stated target, and the arithmetic that gets to S$120,000 with five clients and not thirteen. Heaviest, but not dominant: Letitia believes S$800 to S$1,500 is the real range, and a hard fee test alone would hide that |
| 2. Recurring | 15 | The goal is monthly recurring revenue. A line that ends when a job ends is not the goal |
| 3. Helps and does not replace the client's staff | 15 | A fixed point and a design rule. Breaking it turns the accounts person into a blocker |
| 4. Not advice | 15 | A fixed point. Eric will not sell his judgement by the hour |
| 5. Findable through digital marketing | 15 | The firm sells only this way and does not network. Corpzzy failed in a niche it could not reach well |
| 6. Deliverable with the firm's present people | 10 | The firm has chartered accountants, accounts staff and automation skill in marketing. It has not shown accounts-automation skill, and senior hours are scarce. Weighted lower because the firm can hire, at a cost |
| 7. Hard for a S$75 platform to copy | 10 | Platforms have tools that cost a few dollars a ledger and chartered accountants on staff. Matters for the second year, not the first test, so it carries less weight |

Scores are 1 (worst) to 10 (best). A higher score is always better for the offer (so "not advice" scores 9 when the offer is plainly not advice).

### The scores and what each rests on

Confidence marks follow the skill's rule: no score above 6 for a claim with no buyer evidence unless the evidence is a sourced price or a rule. **Green** = sourced fact. **Amber** = inferred. **Red** = guess.

**(a) The monthly review of every transaction, with a signed findings report**

| Criterion | Score | Evidence | Confidence |
|---|---|---|---|
| Fee | 2 | S$600 to S$1,200 assumed in the 6 October file, after the earlier S$1,200 to S$2,500 was cut back on review. Below the target on every figure used | Amber |
| Recurring | 7 | Monthly by design. But "what it finds after month one" is unknown, and later months may find little (6 October file, "What is not known") | Amber |
| Helps, not replaces | 6 | Only after the redesign: exceptions go first to the client's finance person. As first described it reported on the clerk | Amber |
| Not advice | 9 | Agreed-upon procedures report gives facts, no opinion (https://isca.org.sg/docs/default-source/audit-assurance/aa-standards/ssrs-4400-(revised)(dec-2022).pdf?sfvrsn=eea0e2f8_2) | Green |
| Findable | 2 | "Nobody searches for a service they do not know exists" (6 October file, side-by-side table) | Amber |
| Deliverable | 4 | Needs a signing chartered accountant, working papers and an engagement letter per client per month. Hours unmeasured: a guess of two to four was unsupported, eight to ten hours is possible | Red |
| Hard to copy | 2 | AI review tool at US$7.50 a client a month (https://www.xenett.com/pricing); any chartered accountant in public practice can sign | Green |

**(b) A tiered "accountant plus automation" books-and-reporting ladder like Synergy's**

| Criterion | Score | Evidence | Confidence |
|---|---|---|---|
| Fee | 5 | The ladder's top tier reaches S$2,490, inside the range. But most buyers sit on the lower tiers (S$490, S$1,190), and Counto's S$550 and Sleek's S$600 are the cheaper comparisons. Likely blended fee nearer S$1,000 to S$1,200 (Estimate, no clients) | Amber |
| Recurring | 9 | Monthly subscription, the cleanest recurring shape of the five | Green |
| Helps, not replaces | 2 | Synergy's own words: "without the headcount". The new brief says it must not replace the client's staff. Sold to owners with their own accounts team it conflicts with them | Green |
| Not advice | 7 | Books and reporting. Synergy's top tier includes quarterly CFO sessions, which are advice, and would have to be left out | Amber |
| Findable | 6 | The category is searched and the firm has 15 years of search marketing. But the first results show S$75 to S$550, and the firm's channel reaches foreign founders. Corpzzy failed in the same crowd | Amber |
| Deliverable | 6 | The firm keeps books today and has Zoho Books skill. Its automation experience is in marketing, not accounts | Amber |
| Hard to copy | 2 | Synergy already sells it. Platforms can add a human tier whenever they choose (`02`, durability: at risk) | Green |

**(c) Seat cover when a client's accounts person leaves**

| Criterion | Score | Evidence | Confidence |
|---|---|---|---|
| Fee | 8 | S$2,500 to S$3,500 a month assumed, against a sourced anchor: a hire costs about S$4,100 to S$5,300 loaded plus a S$7,200 to S$12,000 agency fee (Computed, `02`) | Amber (fee is a guess, anchor sourced) |
| Recurring | 2 | Ends when the seat is filled, about three months. Twelve engagements a year at S$2,500 for three months is S$90,000, none of it recurring (`01`). Only a smaller backup service recurs | Green (the arithmetic) |
| Helps, not replaces | 6 | It fills a gap the staff are covering. Safe only if it is never pitched as a reason not to hire. The fourth brief dropped "someone has left" as a message for that reason (`docs/brainstorms/2026-10-05-new-line-brief.md`) | Amber |
| Not advice | 9 | The cleanest of the five (`03`, angle 2) | Green |
| Findable | 5 | A resignation is an event and people search at events. No search volume was looked up (`03`, Part 8) | Red |
| Deliverable | 3 | Needs staff free to do the seat's work. Qualified people are the scarce resource. Worked margin: a loss of S$300 to a surplus of S$2,900 a month on two seats per person, S$2,200 to S$6,400 on three (`03`, Computed). The manpower ministry's rule on sending pass holders to a client's place limits who can do it | Amber |
| Hard to copy | 4 | Agencies supply a person, not supervision. Harvest already offers to place a team member. The employment agency licence is the one hard-to-copy part, and how many accounting firms hold it was not checked | Amber |

**(d) A chartered accountant standing behind the client's own accounts team at month-end, with one page to the owner**

| Criterion | Score | Evidence | Confidence |
|---|---|---|---|
| Fee | 4 | S$1,500 to S$2,500 assumed (`03`, angle 1). Reaches the bottom of Eric's range only on a guess. Counto sells a monthly session with a senior person plus the books for S$550 | Red |
| Recurring | 8 | Monthly by design. Whether an owner keeps paying once the first fright passes is not known | Amber |
| Helps, not replaces | 10 | It is built around the client's own staff | Green |
| Not advice | 7 | Telling a clerk how to book an entry is technical accounting, but Eric has to confirm he is content with that line (`03`, angle 1 fixed points) | Amber |
| Findable | 3 | "Nobody searches for a senior behind my team" (`03`). "Part-time finance manager" might be searched; not looked up | Red |
| Deliverable | 5 | Chartered accountants exist at the firm. Hours per client unmeasured; one reviewer carries about eight clients if the true figure is eight to ten hours each (6 October file) | Red |
| Hard to copy | 3 | Any firm with a chartered accountant can say most of it. Part-time finance directors and a S$550 monthly session are the comparison | Amber |

**(e) A back office for other small accounting practices**

| Criterion | Score | Evidence | Confidence |
|---|---|---|---|
| Fee | 7 | A dedicated offshore accounts seat sells for about S$1,550 to S$3,250 a month (https://www.etisson.com/blog/offshore-staffing-accounting-firms-cost; Penbrothers S$1,600 to S$2,550 for Philippine staff). Those providers serve United States and Australian firms mainly. No Singapore practice has been asked what it pays. Micro practices (70 per cent have 10 or fewer staff) probably cannot pay it (`01`) | Amber |
| Recurring | 8 | An ongoing seat. Stays as long as the practice is short of people | Amber |
| Helps, not replaces | 8 | It adds capacity to the practice's own staff, and the exceptions go to the practice's accounts people. Could be read as a rival to the practice's offshore seat, but that seat is not the firm's staff | Amber |
| Not advice | 9 | Processing and exception clearing. No signed report goes to anyone. The audit partner has to confirm that reading (`01`, "What must be confirmed") | Amber |
| Findable | 6 | The segment is a short public list of about 213 firms with 11 to 100 staff (Computed, `01`) and a dated trigger: a job advertisement. Reaching them is outreach plus one landing page, not search volume. Whether practice owners answer is untested | Red |
| Deliverable | 4 | The firm is itself a practice with the same month-end. But the checking tool is cheap (US$7.50 a ledger) so the fee must be for a seat's work, which the firm has not measured, and its automation experience is in marketing | Red |
| Hard to copy | 4 | Offshore providers can add a Singapore review layer. The practice can buy the tool directly. The firm's difference is being local, regulated and qualified | Amber |

### Weighted scores

Weighted score is the sum of weight times score, divided by 100. Computed.

| Offer | Fee (20) | Recurring (15) | Helps (15) | Not advice (15) | Findable (15) | Deliverable (10) | Hard to copy (10) | Total out of 1000 | Score out of 10 |
|---|---|---|---|---|---|---|---|---|---|
| (e) Back office for practices | 140 | 120 | 120 | 135 | 90 | 40 | 40 | 685 | **6.85** |
| (d) Chartered accountant behind the team | 80 | 120 | 150 | 105 | 45 | 50 | 30 | 580 | **5.80** |
| (c) Seat cover | 160 | 30 | 90 | 135 | 75 | 30 | 40 | 560 | **5.60** |
| (b) Synergy-style ladder | 100 | 135 | 30 | 105 | 90 | 60 | 20 | 540 | **5.40** |
| (a) Review of every transaction | 40 | 105 | 90 | 135 | 30 | 40 | 20 | 460 | **4.60** |

### Does the order depend on the weights

Three other weightings were run, because the weights are the document's own opinion. The second and third are **simulated views, not real ones**, built from what the brief says each person needs.

| Weighting | Fee | Recurring | Helps | Not advice | Findable | Deliverable | Hard to copy | (a) | (b) | (c) | (d) | (e) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Equal (14.3 each) | 14.3 | 14.3 | 14.3 | 14.3 | 14.3 | 14.3 | 14.3 | 4.57 | 5.29 | 5.29 | 5.71 | **6.57** |
| Simulated partner: fee matters most | 30 | 15 | 15 | 15 | 5 | 10 | 10 | 4.60 | 5.30 | 5.90 | 5.90 | **6.95** |
| Simulated business developer: reach and delivery matter most | 10 | 15 | 10 | 10 | 25 | 20 | 10 | 4.25 | 5.65 | 4.85 | 5.35 | **6.30** |

- (e) is first in all four. (a) is last in all four.
- Second place moves: (d) under the base and equal weights, a tie between (d) and (c) under the partner weighting, (b) under the business developer weighting. Second place is a close call, not a result.
- The difference between (d) and (c) in the base case is 0.20 of a point. That is inside the noise of scoring by guess.

### The simulated views on the scores

**Simulated, not real.**

| Simulated person | What they would likely say | Basis in the brief |
|---|---|---|
| The partner (set the fee target) | "The fee is the point. (c) and (e) are the only ones that reach it on a sourced price. I do not want a line that sells my hour." | S$2,000 to S$3,000 target; does not like giving advice |
| The business developer (must sell it) | "Which of these can I actually find buyers for without networking? Seat cover has a moment people search at. A list of 213 practices I can write to. A senior behind your team I cannot describe in a search box. If it fails, it lands on me." | Digital marketing only; has only pitched S$800 to S$1,500; failure lands on her |
| The senior accountant (would deliver it) | "Every one of these needs my time, and nobody has measured how much. (a) and (d) need me to check each flagged item with the client's staff. (c) needs a person free, and I have none. (e) is the one where I check a short list and the work is done by someone else." | The 6 October file: senior hours unmeasured; senior accountants are the scarce resource |
| A sceptical buyer | "I already pay my accounts person. Why pay again on top? If she leaves, cover is worth something. A practice owner would ask whether a competitor will see my clients." | The `02` status-quo finding; the `01` kill pattern |

The simulated views agree with the matrix on one point: the matrix scores (c) high on fee and low on recurring and delivery, which is what the sceptical buyer and the senior accountant say too. That agreement is not independent evidence. All four voices were written by the same author from the same files.

### Quality gates (skill step 3), run honestly

| Gate | Result |
|---|---|
| Signal integrity | **Fail for every score above 6 that is marked amber or red.** No customer data supports any score. The matrix ranks the offers against each other on desk evidence. It does not show that any buyer will pay |
| Confidence honesty | The skill says a confidence of 7 or more without customer evidence is inflation. Overall confidence is held at 4 out of 10 for (e) and 3 out of 10 for the rest. There is a circularity to name: (e)'s fee, findability and recurring scores lean on `01`, which scored the same segment and was itself mostly assumption. The matrix repeats that file's view and does not independently confirm it |
| Framework fit | Pass. Weighted matrix for multi-criteria with competing views, Kano for must-have against pay-more features |
| Tier consistency | Tiers below assigned on the skill's table. Nothing reaches T1 or T2 |
| Actionability | Pass. Each card ends in a specific next step |

### Tier assignment cards

| Offer | Tier | Rationale | Confidence | Next step |
|---|---|---|---|---|
| (e) Back office for practices | **T3** | The only offer with a sourced monthly price in Eric's range for non-advice work and a reachable list, but demand, delivery cost and the rival-practice objection are all untested | 4/10 | Weeks 1 and 2 of the `01` plan: measure hours on the firm's own ledgers; ask the audit partner and insurer the two questions |
| (d) Chartered accountant behind the team | **T3** | Fits the fixed points best on staff and advice, but has no buying moment, no search evidence and a fee that rests on a guess | 3/10 | Look up search volumes for "part-time finance manager" and similar; five owner conversations |
| (c) Seat cover | **T3 as a door, not as the line** | Strongest anchor and the only event trigger, but it ends by design and the firm may not have a person free | 3/10 | Ask two staffing agencies for a written three-month temp quote; measure whether one staff member can cover three seats |
| (b) Synergy-style ladder | **T4** | Already sold by a direct competitor with the same salary comparison; replaces the client's staff, breaking a fixed point | 3/10 | None. Revisit only if Synergy's top tier is found to be failing |
| (a) Review of every transaction | **T4 as a product, kept as an engine** | Lowest on fee, findability and copying. Its engine is reused inside (d) and (e) | 3/10 | None as a product. Measure the hours as part of the (e) test |

### Tier rationale

The matrix says (e) first and (a) last. It does not separate (d), (c) and (b) for second place. What would move any offer up is a buyer saying a price aloud, which no desk work can supply. Before any offer gets marketing money, the firm needs three measurements: senior hours per client, search volume at the trigger, and the number of practices that will pay for a seat.

## Part 3. Pre-mortem on the top two: (e) and (d) (skill: `pre-mortem`)

### Intake, answered from session context (assumed)

| Question | Answer, assumed from session context |
|---|---|
| Initiative | Two, run separately: (e) a close-and-review back office sold to small accounting and corporate-service practices; (d) a chartered accountant behind a client's own accounts team, with one page to the owner |
| Scope | A new line under a separate, unnamed brand; contracts through TanToo Pte. Ltd.; any signed page from Paul Hype Page. Nothing built, nothing sold |
| Target | (e): practices with 11 to 100 staff, about 213 known. (d): locally owned owner-run companies with S$1m to S$10m revenue and one to three accounts staff |
| Timeline | The test starts October 2026 (the `01` 90-day plan). **The failure date is October 2027**, twelve months out, not the skill's usual three, because the target is a year's revenue |
| What failure means | Less than S$120,000 a year in revenue, at a run rate or invoiced. Worked as five clients at S$2,000, four at S$2,500, seven at S$1,500 or ten at S$1,000 a month (Computed) |
| Announcement level | None. A quiet test to a short list |
| Team readiness | One business developer (Letitia), one partner (Eric), no named delivery person, no measured delivery cost, and no written answer yet from the audit partner or the insurer |
| Initiative type | New market entry for (e). GTM pivot for (d). The skill's modifiers add market viability and sales infrastructure for the first, and channel readiness and messaging clarity for the second |
| Owners | The files name only Eric and Letitia. The delivery owner and the audit partner are not named in any file, so they are written as roles that **Eric must fill**. Every owner below is a **proposal** |

### Step 2: it is October 2027, and each has failed

**(e) failed to reach S$120,000. Why.** The causes, in no order yet:

1. Practice owners would not hand client ledgers to a rival, however the contract was worded.
2. Singapore practices paid far less for capacity than the S$1,550 to S$3,250 seen on foreign providers' pages, or never used offshore seats at all.
3. The pool was too small: about 213 firms, with micro practices unable to pay.
4. The firm's checking was inaccurate or cost more to run than the fee, and a mistake in another firm's client ledger created a liability.
5. The audit partner, the insurer, or the practices' own engagement letters and data rules said no.
6. The firm did not do the outreach: one business developer, no networking, a core business that needed her.
7. Practices bought the US$7.50 tool themselves, or an offshore provider added a Singapore review layer.
8. First clients stayed at the entry slice of S$800 to S$1,200 and never added ledgers.

**(d) failed to reach S$120,000. Why.**

1. Nobody felt the lack of a senior behind their team, nobody searched for it, and the landing page brought no enquiries.
2. Buyers compared the fee with a S$550 monthly session plus books, with a part-time finance director, or with nothing, and said "why pay on top of salary". The fee settled at S$600 to S$1,200.
3. Each client took eight to ten senior hours, not two to four. The margin vanished and the one reviewer could carry about eight clients.
4. The accounts person saw the service as surveillance, answered late, and the owner dropped it.
5. Clerks' questions drifted into owner advice. Eric refused, or a written answer caused a loss.
6. The enquiries that arrived were from foreign-owned companies with no accounts team, or from companies the firm audits.
7. Month one found a backlog. Later months found little, and owners asked what they were paying for.
8. A platform or Synergy added a named-senior review layer.

### Step 3: classification, ranked by likelihood and damage

Likelihood and damage are each scored 1 (low) to 5 (high). Rank is their product. These scores are this document's judgement from the files, not data. **Tiger** = deal-blocking: high likelihood and high damage. **Paper tiger** = loud but manageable. **Elephant** = known and accepted.

**(e) Back office for practices**

| Rank | Failure cause | Likelihood | Damage | Product | Class |
|---|---|---|---|---|---|
| 1 | E1. Owners will not give ledgers to a rival | 5 | 5 | 25 | **Tiger** |
| 2 | E2. Singapore practices pay less than the foreign seat prices, or the slice never grows | 4 | 4 | 16 | **Tiger** |
| 3 | E4. Delivery is inaccurate or costs more than the fee | 3 | 5 | 15 | **Tiger** |
| 3 | E5. Audit partner, insurer, engagement letters or data rules say no | 3 | 5 | 15 | **Tiger** (a gate, and cheap to test early) |
| 5 | E3. The pool is too small | 3 | 4 | 12 | Paper tiger |
| 5 | E6. The outreach does not happen | 3 | 4 | 12 | Paper tiger |
| 5 | E8. Clients stay small | 3 | 4 | 12 | Paper tiger |
| 8 | E7. Practices buy the tool or offshore providers copy | 3 | 3 | 9 | **Elephant** (accepted, because it cannot be prevented and arrives later than the first year) |

**(d) Chartered accountant behind the client's team**

| Rank | Failure cause | Likelihood | Damage | Product | Class |
|---|---|---|---|---|---|
| 1 | D1. No buying moment, no search, no enquiries | 5 | 5 | 25 | **Tiger** |
| 2 | D2. The fee settles at S$600 to S$1,200 against comparisons | 4 | 5 | 20 | **Tiger** |
| 3 | D3. Senior hours are higher than assumed | 4 | 4 | 16 | **Tiger** |
| 4 | D4. The accounts person sees surveillance | 3 | 4 | 12 | Paper tiger |
| 4 | D5. Advice line blurs | 3 | 4 | 12 | Paper tiger |
| 4 | D6. The wrong buyers arrive | 4 | 3 | 12 | Paper tiger |
| 4 | D7. No reason to stay after month one | 3 | 4 | 12 | Paper tiger |
| 8 | D8. A competitor copies it | 3 | 3 | 9 | **Elephant** |

### Simulated views on why each failed

**Simulated, not real.** Each person is asked: it is October 2027 and it failed; why.

| Simulated person | (e) failed because | (d) failed because |
|---|---|---|
| The partner | "Practice owners would not trust a rival with their files. I would not either." Possibly also: "I did not appoint a delivery person" | "Clerks' questions turned into advice and I was drawn in. I said no and the offer lost its point" |
| The business developer | "I wrote to sixty practices by LinkedIn and email. Four answered. The conversation always stopped at who owns it." | "I had no search volume to point at. The page cost money and brought foreign founders with no accounts team. I was left selling at S$1,000" |
| The senior accountant | "The routine's output needed checking line by line. It cost more of my time than the fee paid for" | "Eight to ten hours a client. I could carry about eight, at a fee that made my hour worth S$150 or less" |
| A sceptical buyer | "I would not give a competitor my client files. I would also point out that my offshore seat costs less" | "I pay my accounts person already. I did not see what I would be paying for. When she asked about it, she did not like it" |

The four voices agree on the first two causes for each offer. They differ on what dominates: the business developer sees reach, the senior accountant sees hours, the partner sees the advice line, the buyer sees trust and price. Each voice sees the risk closest to their own job. That is a reason to treat all four as live.

### Step 4: Tiger triage

Each narrative says what proves the risk is real within the first sixty days (weeks 1 to 8 of the `01` plan), who owns the response, and what to do. All owners are **proposed**. A role marked "Eric to name" has no name in any file. The rule that owners need a person and a role is not met for those roles, and is listed as an open item.

**(e) E1. Owners will not give ledgers to a rival.** The proof would show in the first conversations. If more than half of the first ten owners reached end the conversation at the point where they learn who owns the service, or at the data question, and fewer than three go on to name a price, the risk is real. It would show by about day 45. Letitia (business development) owns the response. She should say who owns the service in the first paragraph, have the written data schedule and the clause barring approach to the practice's clients ready before the first message, and offer a small slice of ledgers first, as the `01` plan does. If the first ten conversations produce fewer than five owners willing to talk past ownership, stop and change segment, as the plan already says.

**(e) E2. Singapore practices pay less than the foreign seat prices, or the slice never grows.** The proof is in what owners say. If fewer than three of ten name a figure of S$1,500 or above for an offshore seat or a temp, which is the pass mark in `01`, the S$2,000 to S$3,000 seat price is not there and the line falls to Letitia's range. Letitia owns the question. She should ask every owner what they pay now and write it down, and Eric (partner) decides in week 8 whether the line is worth running at S$800 to S$1,200, which needs ten clients and is about 5 per cent of the 213 firms. If a first paid client at the entry slice has not asked for more ledgers by day 60, the plan's expansion trigger is not being met.

**(e) E4. Delivery is inaccurate or costs more than the fee.** The proof is measured, not asked. In weeks 1 and 2, run the routine on the firm's own ledgers for one month-end and record hours, items flagged and items that survive. If the firm's cost for 50 ledgers is above S$1,200 a month, as set in `01`, or if an error is found after the routine has marked a ledger as clean, the risk is real. The delivery owner (Eric to name) owns the measurement. For the first two month-ends the routine only reads and proposes, as `03`'s predecessor brief says. Do not sell until the broker has confirmed in writing that cover reaches this work.

**(e) E5. Gates say no.** The proof is a written answer, or no answer. If the audit partner does not give a written view in fourteen days, or the insurer says TanToo is not covered, or one practice's engagement letters bar subcontracting, the line cannot go to a first sale. Eric (partner) owns the two questions in `01`: the audit partner's view on reporting and independence, and the insurer's view on TanToo. Ask in week 1. If the answer is no, the response is a restructure, such as contracting through Paul Hype Page, and not a workaround.

**(d) D1. No buying moment.** The proof costs nothing and comes first. Look up Singapore search volumes and click prices for "part-time finance manager", "outsource accounts department", "temp accountant" and similar in the first three days. If search volume at those phrases is negligible, or a four-week landing page brings no enquiry from a company with its own accounts staff, the risk is real. Letitia (business development) owns it; she has fifteen years of this skill. Attach the offer to an event, a resignation, a bad year-end, a tax letter, and not to a general need. Stop offer (d) if nothing is found by day 30.

**(d) D2. The fee settles below S$1,200.** The proof is in the first five quotes. If most are pushed below S$1,200, or the objection "why on top of salary" comes up in more than half, the fee is not holding. Letitia owns it. Put a fixed scope and a salary comparison on the page (a finance manager costs S$100,000 to S$140,000 a year, from https://www.roberthalf.com/sg/en/insights/salary-guide/finance-and-accounting) and test two prices. If both fail, this is Letitia's range, and the first-year arithmetic needs seven to ten clients. Eric (partner) then decides whether to run it at that range.

**(d) D3. Senior hours are higher than assumed.** The proof is a timesheet. If the first two clients each take more than six senior hours a month, the economics change. At S$1,500 and ten hours, a senior hour earns S$150. At S$2,500 and eight hours, about S$312 (Computed). Five clients at ten hours is about fifty senior hours a month, or about a third of a person. The senior accountant (Eric to name) owns the log. Cap the questions, let the routine do the tests, and measure the same hours on the firm's own books first. If hours stay above eight, the offer works only at a higher fee for fewer clients.

### Step 5: recommendation

**Conditional go, as a paid demand test only. Not a launch, and no money on a brand or a build until the conditions are met.**

- **Condition 1 (week 1, no cost):** written answers from the audit partner and the insurer. If either is no, hold.
- **Condition 2 (weeks 1 and 2):** measure the hours and cost on the firm's own ledgers. If 50 ledgers cost more than S$1,200 a month, hold (e). If senior hours exceed six a client, reprice (d).
- **Condition 3 (days 1 to 3):** search volumes. If negligible at the trigger phrases, drop (d) from paid advertising and keep it as a second step after (e).
- **Condition 4 (by day 60):** (e) needs ten conversations and three owners naming a seat price of S$1,500 or above. (d) needs five conversations with at least two who would pay S$1,500 or more. If neither is met, stop. This is the stop rule already in `01`.

Four of the Tigers have a named owner only as a role. Until Eric names a delivery person and the audit partner, the owner requirement is not met, and the go is conditional on that too.

### Tiger summary

**Initiative:** (e) back office for small practices; (d) a chartered accountant behind the client's team. **Timeline:** test weeks 1 to 12 from October 2026; judged October 2027. **Recommendation:** conditional go, as a test.

Tigers for (e):
1. E1 refusal to hand over ledgers. Owner: Letitia (business development), proposed. Signal: more than half of ten owners stop at ownership or data. Action: disclose ownership first, written data schedule, slice first.
2. E2 price below the foreign seat prices. Owner: Letitia. Signal: fewer than three of ten name S$1,500 or above. Action: ask what they pay; Eric decides at week 8.
3. E4 delivery cost or accuracy. Owner: delivery person (Eric to name). Signal: cost for 50 ledgers above S$1,200, or an error missed. Action: read-and-propose for two month-ends; broker's written cover.
4. E5 gates. Owner: Eric (partner). Signal: no written audit-partner view in 14 days, or the insurer says no. Action: ask in week 1.

Tigers for (d):
1. D1 no buying moment. Owner: Letitia. Signal: negligible search volume, or zero enquiries in four weeks. Action: check volumes in days 1 to 3; attach to an event.
2. D2 fee below S$1,200. Owner: Letitia. Signal: most of five quotes pushed below S$1,200. Action: salary comparison on the page, two prices.
3. D3 senior hours. Owner: senior accountant (Eric to name). Signal: more than six hours a client in the first two. Action: cap questions, measure first.

### Action register

| Owner (proposed) | Tiger | Signal | Action | When | Status |
|---|---|---|---|---|---|
| Eric (partner) | E5 gates (both offers) | No written audit-partner view in 14 days; insurer says TanToo is not covered | Ask the audit partner and the insurer the two questions in `01` | Week 1 | Pending |
| Delivery person (Eric to name) | E4 cost and accuracy | 50 ledgers cost more than S$1,200 a month, or a missed error | Run the routine on the firm's own ledgers for one month-end; record hours and items | Weeks 1 and 2 | Pending |
| Delivery person (Eric to name) | D3 senior hours | More than six hours a client | Keep a timesheet on the firm's own books and the first two clients | Weeks 1 and 2, then monthly | Pending |
| Letitia (business development) | D1 no buying moment | Negligible volume at trigger phrases | Look up search volumes and click prices | Days 1 to 3 | Pending |
| Letitia | E1 refusal | More than half of ten owners stop at ownership or data | List 60 or more practices with a vacancy; ten conversations; disclose ownership first | Weeks 3 to 8 | Pending |
| Letitia | E2 price | Fewer than three of ten name S$1,500 or above | Ask every owner what they pay for an offshore seat or a temp | Weeks 5 to 8 | Pending |
| Letitia | D2 fee | Most of five quotes below S$1,200 | Run a landing page with a salary comparison and two prices | Weeks 5 to 8 | Pending |
| Eric (partner) | Fee decision | Fewer than three S$1,500 offers in (e); fewer than two in (d) | Decide whether to run at S$800 to S$1,200, change segment, or stop | Week 8 | Pending |

### Paper tigers and elephants, in one line each

- **E3 pool too small.** Five clients is about 2 per cent of the 213 firms, so one in fifty would do. A response rate below that would be the sign. Build the list first.
- **E6 outreach does not happen.** A weekly outreach count agreed with Eric. A shortfall of ten conversations by day 45 is the sign.
- **E8 clients stay small.** Agree the expansion trigger before the first sale.
- **E7 and D8 copying.** Accepted. It arrives after the first year. Sell the work, not the tool.
- **D4 surveillance.** Exceptions go to the accounts person first. A call with them at onboarding.
- **D5 advice blur.** Eric confirms the line in writing before the first sale. A scope letter limits answers to technical bookkeeping.
- **D6 wrong buyers.** A required field on the page: does the company have its own accounts staff, and who audits it.
- **D7 no reason to stay.** Define what the one page contains and track open items from month one.

## Sources and where the figures came from

All carried from earlier files; no new fetches in this run.

- Synergy Accounting: https://synergyaccounting.sg/ (confirmed in the task statement; tier contents from `02`)
- Counto: https://counto.sg/accounting-for-small-business/ and https://counto.sg/cfo-services/
- Osome: https://osome.com/sg/accounting-services-singapore/
- Sleek: https://sleek.com/sg/cfo-services-singapore/ ; cost guide https://sleek.com/sg/resources/small-business-accounting-services-cost-in-singapore/ ; reviews https://nz.trustpilot.com/review/sleek.com
- Timcole: https://timcole.com.sg/fees-summary/
- Abacus: https://abacuscorp.sg/full-time-vs-outsourced-cfo-cost-singapore/ ; Growwth: https://growwthpartners.com/part-time-cfo
- Offshore seats: https://www.etisson.com/blog/offshore-staffing-accounting-firms-cost ; https://penbrothers.com/blog/why-singaporean-smes-should-offshore-accounting-in-the-philippines/
- Harvest Accounting (secondment offer): https://www.harvestaccounting.com.sg/outsourced-accounting-singapore
- Salary and agency fee: https://www.roberthalf.com/sg/en/insights/salary-guide/finance-and-accounting ; https://jte.com.sg/blog/recruitment-agency-cost-singapore/
- Review tool price: https://www.xenett.com/pricing
- Fraud detection data: https://www.acfe.com/-/media/files/acfe/pdfs/rttn/2024/2024-report-to-the-nations.pdf
- Agreed-upon procedures standard: https://isca.org.sg/docs/default-source/audit-assurance/aa-standards/ssrs-4400-(revised)(dec-2022).pdf?sfvrsn=eea0e2f8_2
- Accounting entities (761; 98 per cent small and medium; 70 per cent micro): https://alvinology.com/2025/12/16/isca-unveils-bold-plan-to-future-proof-singapores-small-and-medium-sized-accounting-practices/
- Files: `docs/research/2026-10-06-industry-analysis.md`, `docs/research/2026-10-05-market-evidence-and-ideas.md`, `docs/brainstorms/2026-10-05-new-line-brief.md`, `.agents/product-marketing.md`, `docs/gtm/01-segment-and-buyers.md`, `docs/gtm/02-alternatives-and-market.md`, `docs/gtm/03-positioning-angles.md`

Not found, and so not used: any Singapore price paid by a practice for an offshore seat; any count of corporate service providers outside accounting entities; Singapore search volumes; any survey of owners on what they would pay.

## Appendix A. Skill session rows, recorded here instead of in a log file

The skills write these to `/context/skill-sessions.md`. The brief allows writing only to this file.

```yaml
- type: execution
  skill: prioritization-frameworks
  session_date: 2026-10-06
  pattern: Scoring five offers against the brief's fixed points put the monthly transaction review last and a segment-based offer first, but second place changed with every weighting tried, so only the top and bottom were stable.
  source: surprised
- type: execution
  skill: pre-mortem
  session_date: 2026-10-06
  pattern: The top two offers failed for the same kind of reason (buyer will not hand over or will not pay) and both rested on one unmeasured number, senior hours per client.
  source: surprised
```

## What this framing changes

The framing was: classify the features a buyer expects against those a buyer pays more for, score five whole offers against the fixed points, then assume the top two failed and work back. Set against the five conclusions in the brief.

**Different from the five conclusions**

1. **Conclusion 1 (routine accounting at S$75 to S$550 is a price war).** Stands, and is now sharper at feature level. The price war is the must-have floor: books, filings, GST, payroll for ten, a named chartered accountant, a monthly report, a reply, a published price. What sits above the floor at Synergy's S$2,490 is volume, a forecast and senior sessions. A new line has to supply the floor or sit on top of someone who does.
2. **Conclusion 2 (S$2,000 to S$3,000 buys senior time or a staffed function).** Stands and is narrowed. In the feature evidence the pay-more features at that price are volume, forecasting and senior time. Senior time there is advice. So the non-advice routes to Eric's fee are the ones tied to a person's cost: a seat, whether empty ((c)) or bought by a practice ((e)).
3. **Conclusion 3 (AI lowers cost and has not been shown to raise price).** Stands. In the Kano table, automation behind the scenes is indifferent to the buyer, and "AI" named to an owner of about 50 is a guess at reverse.
4. **Conclusion 4 (the one idea standing is the monthly transaction review).** Changed. As an offer it scores last of the five under every weighting tried. It stays as the engine inside (d) and (e). The Kano table classifies the findings report as indifferent, with delighter possible and untested.
5. **Conclusion 5 (desk research cannot settle demand; a paid test is next).** Stands. This run adds nothing that tests demand. It narrows what to test and in what order, and adds a check that costs nothing: search volumes, before any advertising spend.

**New, and not in the five**

- A feature-level split between expected and paid-for features, which the earlier files had only for whole offers.
- A direct competitor for (b). Synergy already sells it with the salary comparison in its copy, and it replaces the client's staff, so (b) is dropped.
- The ranking of the top two is stable at (e) first. Second place is not stable among (d), (c) and (b). The 0.20 gap between (d) and (c) in the base case is smaller than the error in the scores.
- Both top offers share one unmeasured number. Hours of senior time per client decide margin and capacity for (d), and the cost of running a seat decides it for (e). Measuring them on the firm's own ledgers in weeks 1 and 2 serves both.
- A conflict with the fixed points that the matrix does not show: no offer is both within Eric's fee, recurring, not advice and findable. (c) has the fee and fails on recurring. (d) has the staff fit and fails on findability. (e) comes closest and depends on a segment nobody has asked.

**What stays the same**

- No buyer has been asked. Every score above 6 that is amber or red rests on assumption, and overall confidence is 4 out of 10 at best.
- The matrix partly repeats `01`'s view of the practice segment, which was itself mostly assumption. Agreement between the files is not independent evidence.
- Letitia's range of S$800 to S$1,500 is still the realistic entry fee in every offer. Eric's fee is reached only where the work amounts to a seat, or for the months a seat is empty.
- The audit-independence, insurance and tool-licence questions are still open, and are Tiger E5.
- The simulated views are one author's reading of what four people would say. Nothing was asked of Eric, Letitia, a senior accountant or a buyer.
- The firm still has to prove it can build accurate accounts automation. Its experience is in marketing.
