# Which go-to-market motion should lead, what S$120,000 costs to win, and which triggers can be found online

> **Correction, 6 October 2026, after review.** Two readings in this working paper were found to be wrong and are corrected in `docs/eric/03-research-report.md`, which is the later reading. (1) The figure of S$1,600 to S$2,550 a month from Penbrothers is the salary of an accounting worker in the Philippines, from a salary guide written for small companies. It is not a seat price and not a price paid by accounting practices; the provider's fee is not published. No evidence was found of what a Singapore practice pays for extra staff. (2) Synergy Accounting's page says its buyers are owner-run companies of 5 to 50 staff "whose owner is still the finance department". It stands in for a hire not yet made; it does not replace a client's existing accounts staff. Scores, rankings and recommendations in this paper that rest on either reading should not be relied on.

Date: 2026-10-06. Written for Letitia, Eric and the owner. The new line has no name and is called "the new line".

## How to read this

- **Sourced**: the figure was read on the URL beside it. "Summary" means only a search-result summary was seen, not the page.
- **Computed**: calculated by this document from a public dataset on 6 October 2026. The working is shown.
- **Estimate**: this document's own guess, with the working shown.
- **Assumed from session context**: a skill asked for an input and the answer came from the brief and the four files, not from a person. The owner is asleep and no question was asked.
- Singapore advertising cost figures come mostly from advertising agencies' own guides. Those are marketing pages, not audited data. The skills' own source rules put such pages in the lowest tier. They are used here only as order-of-magnitude ranges, and are cross-checked once against a US data series.
- Nothing here is a measured result for the new line. No buyer has been asked for money.

## What was run

All four skills were invoked with the Skill tool: `gtm-motion-picker` (EPIC, 4 motions), `gtm-motions` (7 motions), `gtm-planner-demand-plan`, `experiment-ideas`.

Departures from the skills' own steps, stated plainly:
- `gtm-motions` hard-blocks without a `/foundation/brain.md`. None exists. `.agents/product-marketing.md` (version 2, written around construction contractors) and the brief were used in its place. Assumed from session context.
- `gtm-motion-picker`'s input questions were answered from the brief. Where an input is unknown (net revenue retention, deal cycle, count of target companies by owner type) the rule was skipped and the result is marked preliminary.
- `gtm-planner-demand-plan` expects a saved journey state and a confirmed positioning. Neither exists. Positioning is unconfirmed, so every engine below is conditional on it. Its source-readiness check: no HubSpot, Ahrefs or Similarweb connection is available in this session, so web research was the fallback. Its step to dispatch the benchmark-researcher agent was not used. The benchmark research was done directly in this session.
- The Learning Close steps of `gtm-motions` and `experiment-ideas` (append to `/context/skill-sessions.md`) were not run. The brief limits writes to this one file.

## 1. Which motion should lead

### What the firm can really do (assumed from session context, from the brief)

| Capability | Rating | Basis |
|---|---|---|
| Search and content marketing | Strong | 15 years in-house: Google, SEO, YouTube, LinkedIn, Facebook, Little Red Note, ChatGPT visibility |
| Video production | None | Stated in the brief |
| Networking and relationship selling | Weak | Stated in the brief |
| Outbound (cold outreach, an SDR) | Weak | Stated; no dedicated person |
| Existing base of foreign-owned client companies | Real, small, mostly without an accounts team | Brief and the 2026-10-05 brief |
| Overseas accounting-firm partners | Real but unmeasured | Brief. Whether any partner has ever referred a client is not known |
| Automation (n8n, respond.io, Zoho Books, WhatsApp) | Real, in marketing | Brief |

### EPIC scoring (gtm-motion-picker)

Two readings are scored, because the brief's buyer and the firm's channel point two ways.

Inputs (all assumed from session context): stage "bootstrapped" (a new line inside an established firm, no outside funding); annual contract value S$9,600 to S$30,000 (S$800 to S$2,500 a month), roughly US$7,400 to US$23,000 at an assumed S$1.30 to the dollar, so inside the US$5,000 to US$50,000 no-adjustment band; deal cycle unknown, assumed 14 to 90 days for an owner-managed company; net revenue retention unknown (no clients yet), so skipped; no self-serve product; geography Singapore, which the skill's table treats as Asia Pacific excluding India.

**Reading A. Local owner-managed company with S$1m to S$10m revenue, reached by search and ads.**

| Step | E | P | I | C |
|---|---|---|---|---|
| Bootstrapped default | 4 | 5 | 6 | 3 |
| Contract value in band | 0 | 0 | 0 | 0 |
| Deal cycle in band | 0 | 0 | 0 | 0 |
| Net revenue retention unknown | skipped | | | |
| Target companies above 10,000 (61,100 in the band, sourced in the 2026-10-05 document) | -1 | | +2 | |
| No self-serve product | 0 | 0 | 0 | 0 |
| No dominant source of deals for a line with no deals | 0 | 0 | 0 | 0 |
| Asia Pacific excluding India | +1 | | | |
| **Final** | **4** | **5** | **8** | **3** |

Result: Inbound/Outbound demand generation (I) leads at 8. Ecosystem second at 4 is not meaningful; Product-led at 5 is a default with no product behind it. No override fired.

**Reading B. Foreign-owned subsidiary watched for its overseas owner, reached through the overseas partner firms.** Same start. Target count not adjusted (unknown). Deal source set to "partnerships" as a hypothesis, not a fact, since the new line has no deals. Asia Pacific +1.

Final: E 7, P 5, I 6, C 3. Ecosystem leads by one point over I.

**What EPIC cannot see.** It scores deal shape and channel type. It does not know that nobody searches for this service. Reading A's "I leads at 8" is therefore a statement about the firm's skills and the size of the pool, not about whether search demand exists. Section 3 deals with that. Net revenue retention and deal cycle are missing, so both scores are preliminary and should be rerun when the first clients exist. Scores change with stage.

### Seven-motion scoring (gtm-motions)

Each motion scored 1 to 5 on four signals. Deal economics fit (D), buyer reachability (R), team and tool readiness (T), time to first signal (S). All scores are this document's judgement, assumed from session context.

| Motion | D | R | T | S | Total | Gate |
|---|---|---|---|---|---|---|
| Paid digital (search and list-based ads) | 4 | 3 | 5 | 5 | **17** | None |
| Inbound (SEO and content) | 4 | 3 | 5 | 2 | 14 | None |
| Partner (overseas firms) | 4 | 3 | 3 | 3 | 13 | None |
| Outbound | 3 | 4 | 1 | 4 | 12 | Readiness 1 of 5: excluded as primary. Part-time secondary allowed |
| PLG | 2 | 2 | 3 | 2 | 9 | Excluded: no self-serve product within 90 days, and the line may not sell software |
| ABM | 1 | 3 | 2 | 2 | 8 | Excluded: contract value below US$25,000 (S$2,500 a month is about US$23,000, borderline) |
| Community | 3 | 2 | 2 | 1 | 8 | None, but lowest |

Why these scores, in one line each:
- Paid digital: the firm can run it tomorrow and sees a signal in days. Reach is 3 and not 5 because buyers search for known services, not this one.
- Inbound: same reach limit, and search content takes months. The firm's own GST guide already appears in search results for the InvoiceNow query, which is why reach is 3.
- Partner: contract value fits a referral share. Readiness 3 because the firm has partners but no record of them referring.
- Outbound: the 30-day vacancy data in section 3 shows the buyers can be named, so reach is 4. The firm is weak at it, so readiness is 1.

**Motion stack.**
- **Primary: paid digital, 17 of 20.** Aimed at buying triggers and at the narrow set of things people do search for, not at the service itself.
- **Secondary: none.** Inbound is within 3 points but fights for the same search audience, which the skill disallows. Partner is funnel-distinct but 4 points behind.
- **Rejected:** Inbound as a separate motion (same funnel as paid; its content is used as landing pages inside the paid motion). Outbound (readiness floor). PLG (no self-serve). ABM (contract value). Community (readiness and slow signal). Partner (4 points behind and unproven), kept as one experiment only, because the existing base and overseas partners make a single test cheap.
- **Sequencing:** paid digital first because it is the only motion that gives a signal inside two weeks. The partner test runs alongside as an experiment, not as a second motion.

**90-day activation (paid digital).**

| Weeks | Milestone | Leading indicator |
|---|---|---|
| 1 to 2 | Landing page with a stated monthly price. Tracking. Keyword volumes measured in the free keyword tool. Experiments 1, 6 and 7 live | Click-through, call requests |
| 3 to 6 | Add the winning trigger query. Add a list-based audience from the vacancy data (experiment 4) | Cost per call request |
| 7 to 10 | Cut losing triggers. Check how many call requests became paid first months | Paid first months |
| 11 to 13 | Scale or cut | Decision metric below |

**Kill criterion (estimate):** if by week 13 the cost of media per paid first month is above S$3,000, or fewer than 3 paid first months have come from ads, cut the motion. S$3,000 is about two months of fee at S$1,500 and is the "high" case in section 2.

### What this does to the brief's own conclusion that "nobody searches for it"

The earlier industry analysis rated the service "unlikely" to be found by search advertising, and that stands for the service itself. What changes is that paid search is still the right first motion, pointed at what people do type at a trigger moment. The motion is the same one the firm already runs. The aim is different.

## 2. The arithmetic of S$120,000 a year at three fees

S$120,000 a year is S$10,000 a month of recurring revenue.

### Clients needed

| Fee a month | Clients (exact) | Clients (whole) | Annual revenue at that count |
|---|---|---|---|
| S$800 | 12.5 | 13 | S$124,800 |
| S$1,500 | 6.7 | 7 | S$126,000 |
| S$2,500 | 4.0 | 4 | S$120,000 |

Two cautions, both computed:
- A client who signs in month 7 of a year brings half a year of fee. Reaching S$10,000 a month by the end of month 12, signing evenly, invoices roughly S$60,000 in that first year, not S$120,000.
- Clients leave. At an assumed 20% a year (estimate, no Singapore figure was found), the firm must replace about 2.6, 1.4 and 0.8 clients a year at the three fees, forever.

### Conversion rates used (all estimates)

| Step | S$800 | S$1,500 | S$2,500 | Basis |
|---|---|---|---|---|
| Lead to booked sales conversation | 40% | 40% | 40% | Qualified lead to meeting is reported at 50 to 60% in one benchmark ([RevenueHero](https://www.revenuehero.io/blog/inbound-conversion-benchmarks-what-good-looks-like), summary). Discounted here because the leads are cold and the service is unknown |
| Conversation to paying client | 25% | 20% | 12% | Demo to close is reported at 20 to 30% (same source, summary). Set lower as the fee rises because the buyer can see a S$550 "virtual CFO" plan ([Counto](https://counto.sg/cfo-services/), from the 2026-10-06 document) and a part-time finance director at S$1,500 to S$4,000. The 12% is a guess |

### Leads and conversations needed

| | S$800 | S$1,500 | S$2,500 |
|---|---|---|---|
| Clients | 13 | 7 | 4 |
| Conversations (clients / close rate) | 52 | 35 | 34 |
| Leads (conversations / 40%) | 130 | 88 | 85 |

The firm holds about one to one and a half sales conversations a week in every case. That is a person's afternoon, not a team.

### Advertising cost

Sourced Singapore benchmarks:

| Benchmark | Figure | Source |
|---|---|---|
| Cost per click, accounting services, Google | S$4.31 | Search summary of Singapore agency guides, e.g. [2Stallions](https://2stallions.com/blog/google-ads-cost-in-singapore-budget-cpc-guide/). Not opened |
| Cost per click, legal and accounting | S$5.50 to S$9.50 | Same summary |
| Cost per click, finance and insurance, Google | S$3.50 to S$6.50 | [First Page Digital](https://www.firstpagedigital.sg/resources/ppc/google-ads-cost-singapore/). Opened |
| Cost per lead, professional services (accounting, consulting, HR) | S$80 to S$180, "well-managed campaigns"; poorly run accounts see two to three times that | Same page. Opened |
| Cost per lead, finance and insurance | S$100 to S$250 | Same page. Opened |
| Cost per lead, professional services, all channels blended | S$45 to S$130 | [Marketing Agency SG](https://marketingagency.sg/cost-per-lead-benchmarks/). Opened. Paid-only is higher, per the page |
| LinkedIn cost per click, Singapore | S$4 to S$12 | Search summary, e.g. [Marketing Agency SG](https://marketingagency.sg/linkedin-ads-cost-singapore/). Not opened |
| LinkedIn cost per lead, financial services / professional services | S$100 to S$280 / S$90 to S$250 | Search summary of [Millennial Minds](https://millennialminds.sg/blog/linkedin-ads-cost-singapore-2026.html). Not opened |
| Facebook cost per click, B2B, Singapore | S$1.50 to S$4.00 | Search summary, [Marketing Agency SG](https://marketingagency.sg/facebook-ads-cost-singapore/). Not opened. Another source quotes about US$145 a lead for B2B on Facebook ([Metadata](https://metadata.io/meta-ads-cost-b2b)), so the S$20 to S$60 lead cost seen elsewhere should not be trusted |
| Cross-check, US, finance and insurance | Cost per click US$3.39, conversion 2.64%, cost per lead US$74.44 | Search summary of WordStream data: [Webtonic](https://www.webtonic.io/blog/google-ads-benchmarks), [WordStream](https://www.wordstream.com/blog/2025-google-ads-benchmarks). Not opened |

Cross-check by working (estimate): S$4.31 a click divided by a 2.64% conversion rate is S$163 a lead. At 5% it is S$86. Both sit inside the S$80 to S$180 range. The US figure of US$74.44 is about S$97 at an assumed S$1.30.

Three lead-cost cases used below: **S$80 (low)**, **S$130 (middle, the centre of the S$80 to S$180 range)**, **S$300 (high, about twice the top of the range, the "poorly run" case and the likely case for a service nobody searches for by name)**.

| Media cost to win the clients | S$800 | S$1,500 | S$2,500 |
|---|---|---|---|
| Low (S$80 a lead) | S$10,400 | S$7,040 | S$6,800 |
| Middle (S$130 a lead) | S$16,900 | S$11,440 | S$11,050 |
| High (S$300 a lead) | S$39,000 | S$26,400 | S$25,500 |
| Middle, per client won | S$1,300 | S$1,634 | S$2,763 |
| Middle, months of fee to repay | 1.6 | 1.1 | 1.1 |
| High, per client won | S$3,000 | S$3,771 | S$6,375 |
| High, months of fee to repay | 3.8 | 2.5 | 2.6 |
| Middle, share of S$120,000 | 14% | 10% | 9% |
| High, share of S$120,000 | 33% | 22% | 21% |

Media only. Excludes agency fees (the sourced guides put these at 10 to 20% of spend, or about S$800 to S$1,200 a month; the firm does this in-house so it is a staff cost), 9% GST on media, Letitia's time, and the cost to deliver.

### What the arithmetic says

1. **Advertising cost is not the obstacle at any of the three fees.** Even in the high case it is a fifth to a third of one year's revenue, and it repays in under four months of fee. Eric's fee does not cost more to find; it needs fewer clients (4 against 13).
2. **The obstacle is the two numbers that are guesses.** Whether leads exist in the first place (nobody searches for the service by name), and whether the close rate holds at S$2,500. If the close rate at S$2,500 is 6% not 12%, leads and cost double: 170 leads and S$22,100 in the middle case. Still affordable. If it is 1 to 2%, the S$2,500 route is closed whatever the ads cost.
3. **Plain statement on Eric's fee.** S$2,500 needs four clients and has no evidence behind it. It exists today only where the buyer compares the service with a senior person's time (a part-time finance director, S$1,500 to S$4,000, from the 2026-10-05 document), not with bookkeeping at S$75 to S$550. The honest route to it is a buyer who cannot get that senior time cheaply: the overseas owner of a Singapore subsidiary. That is the one place in these files where the firm's channel and Eric's fee meet, and it has not been tested.
4. **Delivery cost is not in any of these numbers.** Senior hours per client are still unmeasured. S$2,500 for fewer clients would carry that risk better than S$800 for 13.

## 3. Buying triggers that can be found online

Nobody searches for a service they have never heard of. A trigger is a moment when the buyer is already doing something that is visible, searchable, or both. The test below is for each: how many companies a year, is it public and where, what is typed, and how the firm would reach them.

All "what a buyer types" lines are this document's suggestions. They are not measured. No keyword tool was available. Experiment 1 measures them.

### Summary

| Trigger | Companies a year | Visible publicly | Typed at that moment | Reachable by the firm's strengths |
|---|---|---|---|---|
| Accounts executive vacancy | About 2,000 to 3,600 employers (estimate, from a measured 444 in 30 days) | Yes, with employer name, company number, often the company's web address | Commodity queries that lead into the S$75 price war | Only by list-based ads or outbound; outbound is the firm's weak spot |
| First-time GST registration | Net growth 3,757 corporate (computed). Gross new registrations about 8,800 (estimate) | Not as a list. The register can be checked company by company | "GST registration Singapore", "do I need to register for GST" | Yes: search and content, the firm's strength |
| Newly required to adopt InvoiceNow | Not yet for the target band. Phases begin 2028 | The rule is public. Who is in which phase is not | "InvoiceNow", "GST e-invoicing requirement" | Yes for content now; the demand wave is 2029 to 2031 |
| Losing audit exemption or changing auditor | No count found | No | "Do I need an audit Singapore", "change auditor" | Search yes, but this is the firm's core audit business and has independence limits |
| Founder 55 to 60 thinking of sale or succession | No Singapore count by age found | No age data found in public sources | "How much is my business worth", "business succession planning Singapore" | Paid and content; heavily contested by valuers and brokers |
| Bank asking for management accounts | No count found | No | "Management accounts template", "documents needed for bank loan Singapore" | Search yes, if the query exists |

### Trigger 1. A company advertising an accounts executive vacancy

**Measured, 6 October 2026.** The government job portal's public interface (MyCareersFuture, [mycareersfuture.gov.sg](https://www.mycareersfuture.gov.sg/search/account-services-jobs)) was queried for "accounts executive" and "accounts assistant". Titles were filtered to accounts executive, accounts assistant, accounts officer, accounts clerk and close variants.

| Measure | Count |
|---|---|
| Live postings, filtered titles, posted in the last 30 days | 808 |
| Posted in the last 7 days | 222 |
| Distinct employer company numbers | 444 |
| Postings whose employer name looks like a recruiter or agency (crude keyword match: recruit, consult, staffing, manpower, human) | 187 |
| Postings that show the employer's staff count | 230 of 808. Of these 191 are employers with 10 to 199 staff, 26 under 10, 13 over 200 |
| Postings that show a company web address | 429 of 808 |

What this shows: the vacancy is public, dated, and carries the employer's name and company number. Where staff count is shown, most employers are 10 to 199 people, which is the buyer band.

**Annual count (estimate).** 444 employers in 30 days includes agencies. Remove about a quarter for agencies: about 330. Multiplied by 12 gives 3,960. Allow about 40% repeat employers across months: 330 x 12 x 0.6 is about 2,400. Range stated as 2,000 to 3,600. This covers one portal only. Other job boards were not counted, so the true count is higher. The portal's staff-count field is empty for 71% of postings, so the share in the target band is not known.

**What the buyer types at that moment.** The employer is more likely to be checking what to pay ("accounts executive salary Singapore") or comparing options ("outsource accounting vs hire accountant", "part time accountant Singapore"). The second kind leads straight into the S$75 to S$550 market. This is the weakness of the trigger: it is visible, but the question it provokes is "hire or outsource", which is the price war the earlier documents said to stay out of. The Eric-compatible angle (helps the team) fits "a second pair of eyes for the new hire", which nobody types.

**How the firm would reach them.** Not through search, since the query is a commodity one. Through a list: upload the 444 company names to LinkedIn's matched audiences (the minimum list size is usually a few hundred, to be confirmed) or write to a named person. The first uses a channel the firm already runs. The second is outbound, which the firm is weak at. Messages to a named person need a check against the personal data and do-not-call rules first; that check was not done here. Existing clients and any company the firm audits must be removed first.

### Trigger 2. First-time GST registration

**Count.** GST-registered corporate businesses: 101,293 in 2024 and 105,050 in 2025, so net growth of 3,757 (computed from the [data.gov.sg dataset](https://data.gov.sg/datasets/d_b6cde411e2fa7098022a0e787fc99c90/view); series 2011 to 2025). That is net of companies that de-register. Gross first-time registrations are not published in anything found. Estimate: if 5% of the 101,293 base de-registers a year (assumed, no source), de-registrations are about 5,060, and gross new registrations are 3,757 plus 5,060, about 8,800.

For scale: 58,667 new companies were formed in the year to March 2026, out of 468,894 live companies ([ACRA annual report 2025/26](https://isomer-user-content.by.gov.sg/277/83151873-99f7-49ba-8820-a3c2535b74a5/ACRA%20FY2025%20Annual%20Report.pdf), read from the file). Most new companies do not register for GST.

**The rule.** Compulsory registration applies above S$1m of taxable turnover ([IRAS](https://www.iras.gov.sg/taxes/goods-services-tax-(gst)/gst-registration-deregistration/do-i-need-to-register-for-gst), summary). A company crossing S$1m of turnover has just entered the S$1m to S$10m band the earlier documents define as the larger buyer. That is a sharper fit than any other trigger in this table.

**Visible?** Whether a given company is registered can be checked in the tax authority's GST register by name or company number. A list of recent registrants was not found.

**What is typed.** "GST registration Singapore", "do I need to register for GST", "GST registration threshold". The firm's own guide on new GST requirements appears in the search results for this topic ([paulhypepage.com](https://www.paulhypepage.com/guides/new-gst-requirements-2025/)). This is the trigger where the firm's 15 years of search work gives a real head start.

**Reach.** Search and content, the firm's strength. Competition is every incorporation firm in Singapore. The risk is the same as trigger 1: the query is about the registration, which the firm already sells as a one-off.

### Trigger 3. Newly required to adopt InvoiceNow e-invoicing

**The rule** (per [Hawksford](https://www.hawksford.com/insights-and-guides/gst-registration-einvoicing-singapore), summary; the official page could not be read in full, and an earlier IRAS source confirms the April 2031 end date):

| From | Who |
|---|---|
| 1 April 2026 | All new voluntary GST registrants |
| 1 April 2028 | New compulsory registrants, and existing businesses with supplies up to S$200,000 |
| 1 April 2029 | Existing businesses with supplies up to S$1m |
| 1 April 2030 | Existing businesses with supplies up to S$4m |
| 1 April 2031 | Existing businesses above S$4m |

**Count.** All 105,050 GST-registered companies are covered by 2031. How many sit in each phase was not found. For the S$1m to S$10m band, the wave arrives in 2030 and 2031, three to four years away. Only new voluntary registrants are caught now, and that count was not found.

**Visible?** The rule is. Which company falls into which phase is not.

**What is typed.** "InvoiceNow", "GST e-invoicing requirement", "Peppol Singapore". Volumes unmeasured.

**Reach.** Content now, ads later. This is a good source of leads in 2029 to 2031. In the next 12 months it reaches only a trickle, so it cannot carry a 2027 target.

### Trigger 4. Changing auditors or losing audit exemption

**Count.** None found. The exemption needs two of three tests (revenue up to S$10m, assets up to S$10m, 50 or fewer staff) in two consecutive years ([ACRA](https://www.acra.gov.sg/news-events/news-announcements/reducing-compliance-costs-for-small-companies--review-of-audit-exemption-framework/)). ACRA is reviewing the thresholds and its 2025/26 annual report repeats that. No count of companies that lose exemption, or change auditor, each year was found.

**Visible?** No public list was found.

**Typed.** "Do I need an audit Singapore", "audit exemption", "change of auditor Singapore".

**Reach.** Search works. But a company that has lost exemption is buying an audit, which is the firm's core service and brings the independence limits recorded in the earlier briefs. It is not a trigger for a separate line, and the firm cannot sell a review to a company it audits until the audit partner clears it.

### Trigger 5. A founder aged 55 to 60 thinking about sale or succession

**Count.** No Singapore figure for owners by age was found. What exists: 55% of Singapore entrepreneurs have no succession plan, and 81% want the business to stay in the family (HSBC 2025, cited in the 2026-10-05 document; the sample is wealthy entrepreneurs, so it does not represent ordinary small companies). A Sun Life survey reports 28% of Singapore family business owners have fully developed plans ([Sun Life](https://www.sunlife.com/en/newsroom/news-releases/announcement/sun-life-survey-reveals-nearly-three-quarters-of-asiarsquos-family-business-owners-are-not-prepared-for-succession/124028/), summary). Neither gives a yearly count of owners at the moment of decision.

**Visible?** No. Age of owner was not found in the public company data checked. Eric's "50-year-old business owner" cannot be found by a list.

**Typed.** "How much is my business worth Singapore", "sell my business Singapore", "business succession planning Singapore". These are contested by business brokers and valuers.

**Reach.** Facebook and Instagram let an advertiser target by age and by owner or director interests. That reaches the age group directly, which no other trigger does. Singapore B2B cost per click is S$1.50 to S$4.00 (summary, above). The message has to be a one-off, concrete offer, not a monthly service.

### Trigger 6. A bank asking for management accounts

**Count.** None found. Singapore lenders usually ask for two years of audited or management accounts, the latest management accounts if the year is not closed, and then periodic financials and covenant certificates after approval (search summary of lender and guide pages, e.g. [Standard Chartered](https://www.sc.com/sg/business-government-schemes/sme-working-capital-loan-sme-wcl/), [SG SME Loans](https://sgsmeloans.com.sg/guide-to-sme-loans-in-singapore/)). No count of companies asked each year was found, and the government's SME loan scheme page ([Enterprise Singapore](https://www.enterprisesg.gov.sg/financial-support/enterprise-financing-scheme---sme-working-capital)) gave no loan counts.

**Visible?** No. A bank request is private.

**Typed.** "Management accounts template", "management accounts for bank loan", "documents needed for SME loan Singapore". Volumes unmeasured.

**Reach.** Search, if the queries have volume. This is the best fit for a one-off "banker pack" entry product, and then a monthly pack to meet the covenant reporting that follows. It is the only trigger where the monthly need is built into the event (periodic reporting after approval).

### What the trigger look shows

- Only one trigger is a visible list: vacancies. It is a list of companies, not of a need, and the question it provokes leads to the price war.
- The trigger most likely to find the S$1m to S$10m owner in the act is first GST registration (turnover has crossed S$1m) and it plays to the firm's search strength. But it is a one-off event, so the monthly service has to be sold after it.
- The bank trigger is the only one with a built-in monthly need, and nobody has measured its search volume.
- InvoiceNow is real but late for this band.
- The age trigger cannot be detected from a list. Only paid targeting reaches it.
- Auditor change and audit exemption belong to the firm's audit business, not to a new line.

## 4. Demand plan (gtm-planner-demand-plan)

Positioning is unconfirmed, so this plan holds only if one is confirmed. Starting funnel: none for the new line.

### Executive summary

Four engines, five channels. Lead with the trigger-keyed search engine, test the partner engine in parallel, and keep one outbound-lite test of the vacancy list. Sell a one-off entry product (banker pack or exceptions report) first and the monthly service second, because the evidence shows the triggers are one-off events.

### Design principles

1. **Aim at the event, not the service.** Nobody searches for the service.
2. **Charge before you build.** A paid first month or a paid one-off counts. A call request does not.
3. **Keep the firm out of what it is weak at.** One outbound test only, with a stop rule.

### Candidates discarded

- Community and events: readiness and speed fail (above).
- Free self-serve ledger scanner: the line may not sell software and it would send clients' data into a tool the firm would have to secure and license. Fails the operating screen.
- Video-led content: the firm does no video production.
- Peer groups (BNI at about S$108 a month, from the 2026-10-05 document): a networking motion, the firm's weak spot.

### Engines

| Engine | What it is | Funnel stage | Operating needs | Time to first signal |
|---|---|---|---|---|
| 1. Trigger search capture | Paid search and the firm's own content on trigger queries (first GST registration, management accounts for a bank, InvoiceNow, audit exemption), leading to a priced one-off, then a monthly offer | Awareness to conversion | One marketer, S$1,500 to S$3,000 a month media (estimate from the section 2 cost per click and section 3 query set) | 1 to 2 weeks |
| 2. Overseas partner referral | Partner accounting firms refer subsidiaries of their clients for a monthly watch | Awareness to consideration | Letitia's time, a written referral arrangement (any fee share to be checked against the profession's rules, not done here) | 2 to 6 weeks (estimate) |
| 3. Vacancy list | Weekly pull from the public job portal. List-based ads and a small number of personal messages | Awareness | 2 hours a week, S$1,000 to S$2,000 a month if paid ads are used | 2 weeks |
| 4. Existing-base nurture | Email and WhatsApp (through the firm's current tools) to clients it does not audit and does not keep books for | Consideration | Existing tools, no new spend. Messages need recipient agreement | 1 to 2 weeks |

Health indicators: engine 1, cost per call request and paid first months per S$1,000; engine 2, partners naming a client; engine 3, replies per 50 messages and cost per call request; engine 4, accepts per 20 offers.

Funnel coverage: engines 1 and 3 awareness to conversion, 2 and 4 consideration to conversion. Qualification is not covered; see below.

### Channels

| Channel | Serves engine | Weight | Phase | Monthly spend (estimate) |
|---|---|---|---|---|
| Google search | 1 | High | First 90 days | S$1,500 to S$3,000 |
| Own site content | 1 | Medium | First 90 days | Staff time |
| LinkedIn matched audience | 3 | Medium | Next quarter if experiment 4 passes | S$1,000 to S$2,000 |
| Meta (Facebook and Instagram), age-targeted | 1 (age trigger) | Low | Experiment only | S$500 to S$1,000 |
| Partner channel | 2 | Medium | First 90 days | Staff time |
| Email and WhatsApp to the base | 4 | Low | First 90 days | Existing tools |

Total is S$2,000 to S$4,500 of media a month in the first 90 days if every paid channel runs at once, which is above the S$800 to S$1,200 a month agency-fee range the firm would otherwise pay (the firm does this in-house).

### Activation sequence

First 90 days: engines 1, 2 and 4. Next quarter, conditional on experiment 4 and the section 2 kill criterion: engine 3. Later: Meta and InvoiceNow content when the 2029 wave approaches.

### What this plan does not solve

- Who answers a call request, qualifies the company and checks it is not an audit client.
- Whether the firm can deliver a monthly review at the price: senior hours per client are unmeasured.
- The engagement letter, the liability cap, the insurance, and the report-signing rules in the 2026-10-06 document.
- Measurement. No tracking set-up exists for this line.
- Naming and branding. Whether a report signed by Paul Hype Page may be marketed under another name was not checked.

### Open questions

1. Is the audit-client list available to filter every list before use?
2. Has any overseas partner ever referred a client?
3. Who takes the call and who reviews the work?
4. Is a fee share to a partner acceptable under the profession's rules?

## 5. Ten experiments

Rules for all: two weeks or less, media or cash spend capped as shown, nothing sold to a company the firm audits, no use of the words "audit", "check" or "verification" in the offer (per the 2026-10-06 document), and a signed engagement letter before any paid month starts. "Pays" means money received for a first month or a one-off, not a call, a form or a promise. Pass marks are set before the test and are go-or-stop rules, not statistical proof: the counts are small. Each pass mark is this document's estimate, with its reason.

Ranked by effort against impact (experiment-ideas step 4), cheapest and most decisive first.

| Rank | Experiment | What is sold, to whom | Spend cap | Pays means | Pass mark (set in advance) | Why that mark |
|---|---|---|---|---|---|---|
| 1 | **Price on the renewal quote.** Add an optional line "monthly exceptions review, S$1,500" to the next 20 renewal quotes to non-audit clients whose books the firm does not keep. Warm contacts, which tests price and not reach | Existing clients | S$0 | First month paid | At least 2 of 20 accept (10%). Fewer than 1 is a stop | Cross-selling inside a base is the cheapest signal. The 10% mark is a guess; no sourced attach rate was found |
| 2 | **Partner pitch.** Offer 10 overseas partner firms a monthly "subsidiary watch" for their clients' Singapore companies at S$2,500, and ask each to name one client | Overseas owners | S$0 | A named client agrees to a paid first month | At least 2 partners name a client and at least 1 client pays | Four clients make S$120,000 at this fee, so one in the first two weeks is a fair first step. The only test of Eric's fee on the channel the firm already owns |
| 3 | **Warm contacts at S$2,500.** Letitia offers the service to 8 owners she already knows (including her construction contacts), at S$2,500, paying month one up front. Record each objection and any mention of a S$550 plan | Local owners | S$0 | First month paid | At least 2 of 8 pay. If 0 pay, record the lowest price any would accept | Tests the fee, not the reach. Warm contacts overstate demand, so a miss here is a strong stop |
| 4 | **Vacancy-list letter.** Take 60 employers from the portal list (agencies, clients and audit clients removed). Send a short plain message offering "a second pair of eyes on your new accounts hire's first 90 days" at S$1,500 | Employers hiring | S$0 | First month paid | At least 5 replies (8%), at least 2 calls and at least 1 pays | No sourced cold-reply rate was found; the 8% is a guess. Messages need a check against the personal data and do-not-call rules first |
| 5 | **Price-ladder fake door on trigger search.** Three ad groups (first GST registration, management accounts for a bank, InvoiceNow) each pointing to a page that shows one price (S$800, S$1,500 or S$2,500) and a "pay first month" button that books a call and sends an invoice | Search | S$1,500 media (about 350 clicks at S$4.31) | First month paid | At least 8 call requests (cost per request at or below S$190) and at least 1 paid at S$1,500 or more | S$190 is the working figure for the middle S$130 case plus about a third; the estimate in section 2 says that cost is affordable. Fewer than 4 requests means the search demand is too thin at this budget |
| 6 | **Banker-pack one-off.** Search ads on bank-document queries offering a one-off management accounts pack at S$900 | Search | S$800 | One-off paid | At least 2 sales | At S$900 a sale and media of S$400 a sale, the media is under half the sale. If a one-off sells but experiment 5's monthly does not, that is the finding |
| 7 | **Audit-exemption self-check.** A free self-check form on the firm's site and newsletter ("do you still qualify for audit exemption?") followed by a paid S$300 one-off review. Only for companies the firm does not audit | Own site | S$0 | S$300 paid | At least 3 paid from at least 25 form completions (12%) | Cheapest way to see whether anyone pays even a small sum on a trigger. [GENERIC: other firms publish exemption checkers] |
| 8 | **Floor test.** Offer the 10 best prospects from experiments 3 to 6 who said no a paid one-month sample at S$300 | Declined prospects | S$0 | S$300 paid | At least 3 of 10 pay | If nobody pays S$300 for a sample, S$1,500 a month is out of reach; if several do, the monthly price is the barrier, not the idea |
| 9 | **LinkedIn matched audience.** Upload the 444-company vacancy list. Offer a page with a stated S$1,500 price and a booked call | Employers hiring | S$1,500 | First month paid | At least 6 call requests (cost per request at or below S$250, the top of the sourced LinkedIn range) and at least 1 pays | A paid way to reach a detected trigger without the outbound the firm is weak at |
| 10 | **Age-targeted step-back snapshot.** Facebook and Instagram ad to owners and directors aged 50 to 65: a paid S$1,500 one-off "what is the company worth with the owner's own costs removed" snapshot | Older owners | S$800 | One-off paid | At least 2 paid | Tests Eric's 50-year-old owner directly, a hypothesis the 2026-10-05 document says is untested. [GENERIC: valuers and brokers run the same ads] |

Total media: about S$4,600 plus 9% GST, with experiments 5, 6, 9 and 10 using all of it.

Reading the results together:
- If experiment 1 or 2 passes and 5 fails, the base or the partners can sell the line but search cannot find it. Back the partner and base route.
- If 5 and 6 pass for the one-off and not for the monthly, the line is a pair of one-off products with no subscription yet.
- If 3 and 8 fail, the fee, not the channel, is the problem, and the S$800 to S$1,500 route is all that is left.

**Strong candidates for experiment-doc (pressure-testing):** experiments 2, 5 and 1.

## 6. What this framing changes

**Against the five conclusions in the brief.**

1. *Routine accounting sells at S$75 to S$550 and is a price war.* **Same.** One addition: the most visible trigger, the vacancy, provokes a "hire or outsource" search that lands in that war. A trigger is not a way out unless the offer behind it is not a commodity.
2. *S$2,000 to S$3,000 buys senior time or a staffed function.* **Same, with a sharper cost.** The arithmetic shows S$2,500 needs 4 clients, not 13, and finding them costs about the same in advertising in every case (middle case S$11,050 against S$16,900 for S$800). So Eric's fee is a close-rate and anchor question, not an advertising-cost question. No buyer was found who pays it for this service. It exists only against a senior-person comparison, and the only buyer in these files who cannot get one cheaply is the overseas owner.
3. *AI lowers delivery cost; nobody has shown it raises price.* **Same.** Nothing in this framing touches it.
4. *The one idea standing is a monthly review of every transaction at S$600 to S$1,500.* **Changed in how it is sold, not in what it is.** The earlier documents rated it "unlikely" to be found by search. The service still is. But it can be reached through events: first GST registration, a bank's request, an accounts hire. Each is a one-off event. The framing suggests selling a paid one-off first (the banker pack, the exemption review, the step-back snapshot) and the monthly review second. The bank trigger is the only one with a monthly need built in (periodic reporting after approval).
5. *Desk research cannot settle demand; a paid demand test is next.* **Same, now specified.** Ten tests, each with a pass mark, and each counting money received.

**What is new.**
- The motion that leads is paid digital aimed at triggers, not at the service. It is the firm's own strength, and it is the only motion that gives a signal in two weeks. EPIC and the seven-motion score agree on the family (inbound and paid), and disagree on nothing the firm can act on.
- A measured, public, dated list of employers advertising accounts vacancies exists: 444 employers in 30 days on one portal. It is a list of companies, not of a need.
- First-time GST registration is the trigger that most closely finds a company entering the S$1m to S$10m band and fits the firm's search strength.
- InvoiceNow is late for the target band: the S$1m to S$4m existing registrants are due 1 April 2030, above S$4m 1 April 2031.
- The age hypothesis cannot be found from any list; only age-targeted ads reach it, and experiment 10 tests it.
- Partner referral is the only route to Eric's fee on a channel the firm already owns. It scored 13 and not first because it is unproven.

**What stays the same.** No measured demand exists for the new line at any fee. Delivery cost and senior hours are unmeasured. The audit-client and signing-rule gates in the 2026-10-06 document still apply to every experiment. The firm's weakness at networking and outbound still caps what can be done with any list.

## Sources

Opened and read:
- [ACRA annual report 2025/26](https://isomer-user-content.by.gov.sg/277/83151873-99f7-49ba-8820-a3c2535b74a5/ACRA%20FY2025%20Annual%20Report.pdf): 468,894 live companies and 58,667 new companies formed in the year to 31 March 2026; read from the downloaded file.
- [ACRA business registry statistics](https://www.acra.gov.sg/resources/business-registry-statistics/): 639,086 live entities as at September 2026.
- [data.gov.sg: GST businesses by entity type](https://data.gov.sg/datasets/d_b6cde411e2fa7098022a0e787fc99c90/view): series read through the dataset's data interface, 2011 to 2025.
- [MyCareersFuture](https://www.mycareersfuture.gov.sg/search/account-services-jobs): vacancy counts, read through the portal's public interface on 6 October 2026.
- [First Page Digital](https://www.firstpagedigital.sg/resources/ppc/google-ads-cost-singapore/): cost per click and per lead ranges (agency page).
- [Marketing Agency SG: cost per lead benchmarks](https://marketingagency.sg/cost-per-lead-benchmarks/) (agency page).
- [Hawksford: InvoiceNow phases](https://www.hawksford.com/insights-and-guides/gst-registration-einvoicing-singapore) (adviser page).
- [Paul Hype Page: GST guide](https://www.paulhypepage.com/guides/new-gst-requirements-2025/): appears in search results for the InvoiceNow topic.

Search-result summaries only, not opened:
- [2Stallions](https://2stallions.com/blog/google-ads-cost-in-singapore-budget-cpc-guide/), [Marketing Agency SG LinkedIn](https://marketingagency.sg/linkedin-ads-cost-singapore/), [Millennial Minds](https://millennialminds.sg/blog/linkedin-ads-cost-singapore-2026.html), [Marketing Agency SG Facebook](https://marketingagency.sg/facebook-ads-cost-singapore/), [Metadata](https://metadata.io/meta-ads-cost-b2b), [Webtonic](https://www.webtonic.io/blog/google-ads-benchmarks), [WordStream](https://www.wordstream.com/blog/2025-google-ads-benchmarks).
- [RevenueHero](https://www.revenuehero.io/blog/inbound-conversion-benchmarks-what-good-looks-like).
- [IRAS: do I need to register for GST](https://www.iras.gov.sg/taxes/goods-services-tax-(gst)/gst-registration-deregistration/do-i-need-to-register-for-gst), [IRAS InvoiceNow announcement](https://www.iras.gov.sg/news-events/newsroom/committee-of-supply-2026--extension-of-gst-invoicenow-requirement-to-all-gst-registered-businesses-by-april-2031) (page content could not be read in full; the April 2031 end date is from its title).
- [ACRA audit exemption review](https://www.acra.gov.sg/news-events/news-announcements/reducing-compliance-costs-for-small-companies--review-of-audit-exemption-framework/).
- [Sun Life succession survey](https://www.sunlife.com/en/newsroom/news-releases/announcement/sun-life-survey-reveals-nearly-three-quarters-of-asiarsquos-family-business-owners-are-not-prepared-for-succession/124028/).
- [Standard Chartered SME working capital loan](https://www.sc.com/sg/business-government-schemes/sme-working-capital-loan-sme-wcl/), [SG SME Loans guide](https://sgsmeloans.com.sg/guide-to-sme-loans-in-singapore/), [Enterprise Singapore: Enterprise Financing Scheme](https://www.enterprisesg.gov.sg/financial-support/enterprise-financing-scheme---sme-working-capital).
- [Counto: CFO services](https://counto.sg/cfo-services/) and other prices are carried from the 2026-10-06 document.

Not found: Singapore data on how often companies change accountant or auditor; owner age by company; gross new GST registrations; companies losing audit exemption; any count of bank requests for management accounts; search volumes for any trigger query.
