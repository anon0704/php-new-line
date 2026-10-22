An accounting job ad is a weak and ambiguous buying signal, and the contractor lane is the one that can be built from licensed open data. The notes below are research, not legal advice. Anything not opened in a primary source is marked unverified.

As of 22 October 2026.

## 1. Academic and published research

**Job postings are evidence of hiring and future performance, not evidence that the firm will buy outsourced accounting.**

Guti├®rrez, Lourie, Nekrasov and Shevlin, in *Management Science* (July 2020), studied online job postings of companies and found that changes in the number of postings are positively associated with later growth in employees, SG&A, sales and earnings. The link is stronger when the hiring looks like growth rather than replacement. Investors also react to the change. The paper is about disclosure to the stock market, using US data, not about buying bookkeeping. ([doi.org/10.1287/mnsc.2019.3450](https://doi.org/10.1287/mnsc.2019.3450), published 1 July 2020; working-paper version dated 16 July 2019.)

Chen and Li, in *Review of Accounting Studies* (9 August 2023), used posting and closing dates for about 30 million ads by 3,540 US public companies from August 2007 to December 2018. Shorter vacancies in low-skill jobs, and longer vacancies in high-skill jobs, were associated with higher later profitability. A one-standard-deviation change lined up with about 5% to 6% of average quarterly return on assets. Again, this is a performance signal, not a services-purchase signal. ([link.springer.com/article/10.1007/s11142-023-09797-2](https://link.springer.com/article/10.1007/s11142-023-09797-2), published 9 August 2023.)

A vendor analysis at Bloomberry compared software purchases by companies with 200 to 1,000 employees. Companies whose total job openings rose by 20% or more averaged 2.82 software purchases, against 2.64 where openings did not rise: about 7% more. The author treated a rise in openings as an early and weak signal, because the tool is often bought after the people are actually hired. Publication date: unverified. The sample is software, not Singapore accounting. Later marketing pages repeat the same 7% figure; they are not a second study. ([bloomberry.com/blog/i-analyzed-1m-software-purchases-to-find-the-strongest-buyer-intent-signals/](https://bloomberry.com/blog/i-analyzed-1m-software-purchases-to-find-the-strongest-buyer-intent-signals/), retrieved 22 October 2026.)

No peer-reviewed study was found that tests ÔÇ£this firm is advertising for a bookkeeperÔÇØ as a predictor that it will hire an external accounting firm. Practitioner guides argue the opposite reading is often right: a bookkeeping hire is how a firm brings the work in-house once volume is steady, while outsourcing fits when the work is below a full-time role or the owner is the bottleneck. Those guides are sales content, not controlled studies. ([everstonecpa.com/in-house-vs-outsourced-bookkeeping](https://www.everstonecpa.com/in-house-vs-outsourced-bookkeeping), retrieved 22 October 2026.)

**Public business lists are a record-linkage problem, and the reliable key is a unique id.**

Fellegi and Sunter, *Journal of the American Statistical Association* (1969), set the standard model: compare fields, score agreement, and allow three outcomes ÔÇö match, non-match, and ÔÇ£send to a person to review.ÔÇØ ([doi.org/10.1080/01621459.1969.10501049](https://doi.org/10.1080/01621459.1969.10501049), 1969.)

WinklerÔÇÖs Census Bureau review (1999) restates that foundation and the practical failure modes: weights, cut-offs, and error in the fields you match on. ([census.gov PDF rr99-04](https://www.census.gov/content/dam/Census/library/working-papers/1999/adrm/rr99-04.pdf), 1999.)

The Coleridge Initiative textbook notes that the US Census Longitudinal Business Database mostly links establishments with exact numeric identifiers. Name and address matching is the repair step when mergers and other events break those identifiers, and those broken links bias business statistics if left unfixed. ([textbook.coleridgeinitiative.org/chap-link.html](https://textbook.coleridgeinitiative.org/chap-link.html), retrieved 22 October 2026.)

A handbook chapter on establishment linkage says the same method used for people also applies to firms: exact id when you have it, otherwise string comparison on names (Jaro/Winkler-style) plus other fields, with preprocessing doing much of the work. Probabilistic scores still need a human threshold. ([doi.org/10.1002/9781119672333.ch33](https://doi.org/10.1002/9781119672333.ch33), retrieved 22 October 2026.)

Getoor and MachanavajjhalaÔÇÖs VLDB tutorial (2012) separates pairwise matching from clustering records into one canonical entity. Comparing every record with every other record is quadratic. Blocking (only compare records that share a cheap key) is what makes it practical. They also flag temporal change and identity management as open problems, which is the ÔÇ£same company, new name, later fileÔÇØ issue. ([doi.org/10.14778/2367502.2367564](https://doi.org/10.14778/2367502.2367564); [PDF](http://vldb.org/pvldb/vol5/p2018_lisegetoor_vldb2012.pdf), 2012.)

Statistics CanadaÔÇÖs overview distinguishes deterministic linkage (a unique identifier) from probabilistic linkage (several weak fields when the identifier is missing or dirty). ([statcan.gc.ca, 18-001-x2016001](https://www150.statcan.gc.ca/n1/pub/18-001-x/18-001-x2016001-eng.htm), page current as retrieved 22 October 2026; the FellegiÔÇôSunter citation inside it is 1969.)

**Lead scoring for a two-person team has no supporting study in what was retrieved.** No peer-reviewed paper turned up that validates a predictive score for a small professional-services prospect list. The closest published result is about a different object: inbound web enquiries, not outbound job-ad prospects. Oldroyd, McElheran and Elkington (*Harvard Business Review*, March 2011) reported that, among 1.25 million leads at 42 US companies, contacting within an hour was nearly seven times as likely to produce a qualifying conversation as contacting an hour later, and more than 60 times as likely as waiting 24 hours. In a separate audit of 2,241 firms, 23% never answered a test lead. One cause they name is pulling leads out of the database once a day. That study is 15 years old, US, and about people who already asked for contact. It does not measure a MyCareersFuture ad. ([hbr.org/2011/03/the-short-life-of-online-sales-leads](https://hbr.org/2011/03/the-short-life-of-online-sales-leads), March 2011.)

**Scraping legality in the research literature is a checklist, and it is mostly not Singapore law.** Krotov, Johnson and Silva, *Communications of the Association for Information Systems* (2020), list the questions a scraping project has to answer: whether the terms forbid scraping, whether the contents are copyrighted, whether access has already been blocked, whether `robots.txt` disallows it, whether the crawl can damage the server, and whether the data exposes private or confidential material or produces biased decisions. The legal theories they review (unauthorised access, contract, copyright, trespass to chattels, trade secrets) are drawn largely from US writing. They are not a statement of Singapore law. ([doi.org/10.17705/1cais.04724](https://doi.org/10.17705/1cais.04724); author copy dated 15 December 2020, [digitalcommons.murraystate.edu](https://digitalcommons.murraystate.edu/cgi/viewcontent.cgi?article=1071&context=faculty).)

No Singapore judgment on reading a public webpage was retrieved. US cases about the Computer Fraud and Abuse Act should not be treated as the position in Singapore.

## 2. Community practice

**People do use job ads as a sales trigger. The repeated regret is that the raw list is the wrong list, and that nobody publishes conversion.**

A December 2024 post on r/ColdEmailMasters describes the failure mode directly: scraping ÔÇ£companies hiring BDRsÔÇØ mostly returns the recruitment agencies those companies hired, so the outbound mail goes to the agency. The suggested fix is to qualify the employer before any sequence. The post is one personÔÇÖs method, with no results. ([reddit.com/r/ColdEmailMasters/comments/1hbygv1](https://www.reddit.com/r/ColdEmailMasters/comments/1hbygv1/scraping_job_postings_why_half_your_leads_are/), 11 December 2024.)

A June 2026 r/GrowthHacking post claims an agent turned CRM-admin job ads into 17ÔÇô21 outbound sequences a day. A comment asks for the conversion rate; no answer appears in the retrieved thread. Another comment calls a job ad ÔÇ£pre-intent.ÔÇØ Treat the volume claim as unverified marketing. ([reddit.com/r/GrowthHacking/comments/1tv5oak](https://www.reddit.com/r/GrowthHacking/comments/1tv5oak/we_turned_job_postings_into_a_buying_signal/), 2 June 2026.)

Hacker News ÔÇ£Who is hiring?ÔÇØ has been productised as a lead source (public thread, company name, URL, role, sometimes an apply address). Examples are small open-source or commercial wrappers, not evaluated pipelines: [github.com/writeonlycode/leadforge](https://github.com/writeonlycode/leadforge) (retrieved 22 October 2026) and an OpenLeads pull request that says the useful output was a domain plus a real apply address, and that other sources had been returning empty results in silence ([github.com/Samyrrrrrr990/openleads/pull/6](https://github.com/Samyrrrrrr990/openleads/pull/6), retrieved 22 October 2026). That is a quality story about one projectÔÇÖs own bug, not evidence that job-ad leads convert.

**Deduplication in the tools people actually ship is probabilistic, and it expects a human training or review step.**

`dedupe` learns match rules from human labels and is aimed at spreadsheets of names and addresses that do not share an id. ([github.com/dedupeio/dedupe](https://github.com/dedupeio/dedupe), retrieved 22 October 2026.)

Splink, from the UK Ministry of Justice, implements a FellegiÔÇôSunter model, can run on a laptop, and clusters pairs into an estimated entity id. Its own description says it is for datasets that lack a unique identifier. ([github.com/moj-analytical-services/splink](https://github.com/moj-analytical-services/splink/), retrieved 22 October 2026.)

For this firm the unique identifier exists (the UEN). Community tools are the fallback for the residual name-only cases, not the primary key.

**Small teams abandon any tracker that asks for more than the next action.**

On r/sales (23 March 2026), one high-scoring reply says a sheet with deal, stage, next action and follow-up date outperformed the CRMs that person had tried, because extra fields stop being filled after the second week. Another reply splits the system in two: a short list of account, last touch, next action and next date, kept separate from management reporting. ([reddit.com/r/sales/comments/1s1nosf](https://www.reddit.com/r/sales/comments/1s1nosf/how_do_you_actually_keep_track_of_quotes_and_deals/), 23 March 2026.)

On r/CRM (30 August 2026), the complaint is the same from the other side: after a CRM rollout with long forms, reps kept a private sheet and typed the deal into the CRM only after it was won. Forecasts then showed an empty pipeline. ([reddit.com/r/CRM/comments/1w2mw2a](https://www.reddit.com/r/CRM/comments/1w2mw2a/sales_reps_are_completely_ghosting_our_crm_for/), 30 August 2026.)

The pattern across these threads: the tracker that survives is the one the runner updates in one pass. Counts for a manager can be derived from that. A second ÔÇ£realÔÇØ sheet, or a CRM that is only filled at the end, means the control log is fiction.

## 3. Singapore specifics

**PDPA data-protection rules still carve out business contact information. The carve-out is factual, not a blanket ÔÇ£B2B is fine.ÔÇØ**

Section 4(5) of the Personal Data Protection Act 2012, as published on Singapore Statutes Online and retrieved 22 October 2026, says that except where business contact information is expressly mentioned, Parts 3, 4, 5, 6 and 6A do not apply to it. ([sso.agc.gov.sg/Act/PDPA2012](https://sso.agc.gov.sg/Act/PDPA2012?ProvIds=pr4-), retrieved 22 October 2026.)

The Act defines business contact information as an individualÔÇÖs name, position, business telephone number, business address, business email, business fax, and similar information, not provided by the individual solely for personal purposes. (SSO text of the Act, retrieved 22 October 2026.)

PDPCÔÇÖs Advisory Guidelines on Key Concepts (17 May 2022) say the organisation does not need consent to collect, use or disclose business contact information, and does not have to meet the other data-protection obligations for it. A business card dropped at a seminar for future business invitations is their example of business contact information. The same card, handed over to join a gym, is not, because it was given for a personal purpose. Sole proprietors and partners can fall inside the definition when the details were given for the business. ([PDPC Key Concepts PDF, 17 May 2022](https://www.pdpc.gov.sg/-/media/Files/PDPC/PDF-Files/Advisory-Guidelines/AG-on-Key-Concepts/Advisory-Guidelines-on-Key-Concepts-in-the-PDPA-17-May-2022.pdf).)

**The Do Not Call registry is about calls, texts and fax to a Singapore number. It is not the email regime.**

PDPCÔÇÖs Do Not Call guidelines (1 February 2021) say a person must check the registry before sending a ÔÇ£specified messageÔÇØ to a Singapore telephone number, unless there is clear and unambiguous consent in a form that can be proved. The three registers are voice, text, and fax. ([PDPC DNC guidelines PDF, 1 February 2021](https://www.pdpc.gov.sg/-/media/Files/PDPC/PDF-Files/Advisory-Guidelines/Advisory-Guidelines-on-the-DNC-Provisions-1-Feb-2021.pdf).)

The Eighth Schedule, paragraph 1, excludes several categories from ÔÇ£specified message.ÔÇØ The one that matters here is a message sent to an organisation, other than an individual acting in a personal or domestic capacity, for any purpose of the receiving organisation. ([sso.agc.gov.sg/Act/PDPA2012, Eighth Schedule](https://sso.agc.gov.sg/Act/PDPA2012?ProvIds=Sc8-), retrieved 22 October 2026.) The 1 February 2021 guidelines label this paragraph 1(g) and give the example: calling the HR manager of a company on her business number, taken from the company website, to sell something the company would use, is not a specified message. Asking that same person, on the same call, to buy something for her family is outside the exclusion.

PDPCÔÇÖs public spam page states that unsolicited commercial email in bulk is covered by the Spam Control Act and is not regulated by PDPC. A DNC complaint is for voice, text or fax. ([pdpc.gov.sg spam page](https://www.pdpc.gov.sg/complaints-and-reviews/before-you-lodge-a-complaint-with-us-3/spam), statement retrieved 22 October 2026; a later fetch of the same URL rendered a menu rather than the article, so the page layout may have changed.)

**Email has its own statute, and publishing an address is not consent.**

Spam Control Act 2007, section 5: a message is unsolicited if the recipient did not request it or consent to it. The recipient is not treated as having requested or consented merely because the address was published by or for them. Section 6 deems messages ÔÇ£in bulkÔÇØ if there are more than 100 with the same or similar subject in 24 hours, more than 1,000 in 30 days, or more than 10,000 in a year. Section 11 requires unsolicited commercial messages sent in bulk to meet the Second Schedule. The individual labelling rules in that Schedule were not quoted here. Section 9 forbids sending a message to addresses obtained by a dictionary attack or by address-harvesting software. That software is defined in section 2 as software specifically designed or marketed to search the internet for electronic addresses and to collect them. Section 13 allows a person who suffered loss to sue. ([sso.agc.gov.sg/Act/SCA2007](https://sso.agc.gov.sg/Act/SCA2007?ProvIds=pr2-,pr5-,pr6-,pr9-,pr11-,pr13-), retrieved 22 October 2026; revised edition incorporating amendments to 1 December 2021.)

Whether a given script is ÔÇ£address-harvesting software,ÔÇØ and whether a particular mobile number is a business number, are legal judgments. They are unverified for this firmÔÇÖs facts.

**data.gov.sg may be used commercially, with attribution, and with no rights over personal data in the file.**

The Singapore Open Data Licence version 1.0, retrieved 22 October 2026, gives a worldwide, perpetual, royalty-free, non-exclusive licence to use, copy, modify and adapt the datasets, commercially or not. It does not grant rights over personal data in the dataset, over third-party rights the agency cannot license, or over patents, trademarks and designs. Use must not imply official endorsement. Products that use the data need a conspicuous notice naming the dataset, the access date, the source, and a link to the current licence. Data are ÔÇ£as is,ÔÇØ with no warranty of accuracy, completeness or continued availability. The agency can terminate the licence on breach. ([data.gov.sg/open-data-licence](https://data.gov.sg/open-data-licence), retrieved 22 October 2026.) The page itself shows no ÔÇ£last updatedÔÇØ date. GovTechÔÇÖs developer portal says data.gov.sg is free for commercial and personal use (last updated 7 March 2025). ([developer.tech.gov.sg](https://www.developer.tech.gov.sg/products/categories/data-and-apis/data-gov-sg/pricing).)

API access sits under extra terms: credentials where issued, no disruption of the service, and monitoring of use. ([gbbp.data.gov.sg/privacy-and-terms](https://gbbp.data.gov.sg/privacy-and-terms), retrieved 22 October 2026.) The ACRA collection page shows a public metadata query and says an API key raises rate limits. ([data.gov.sg/collections/2/view](https://data.gov.sg/collections/2/view), retrieved 22 October 2026.)

**MyCareersFuture does not, in the terms that could be read, offer a public API. The terms restrict copying and automated access.**

The terms at `employer.mycareersfuture.gov.sg/terms-of-use`, retrieved 22 October 2026, say they bind visitors as well as logged-in employers, and that they cover the site and its subdomains. They are published by Workforce Singapore. Clauses that bear on collection:

- Users will not reproduce or exploit website content except as the terms allow.
- ÔÇ£You will not use any software to post job postings on the Website and will only access the Website from the front-end Website user interface.ÔÇØ
- Caching of the site or its content is strictly prohibited unless WSG has given written permission. So is framing. Hyperlinking also needs written permission under that clause.
- Website content may not be stored in a retrieval system or transmitted without written permission.
- The licence to use the services is a personal, non-transferable licence ÔÇ£solely within the scope of your status as an Employer.ÔÇØ
- WSG may block an IP address without giving a reason.

The jobseeker terms URL (`mycareersfuture.gov.sg/terms-of-use`) returned no readable text on 22 October 2026. Whether a separate jobseeker document is narrower is unverified.

Public GitHub notebooks call an unauthenticated jobs backend. That shows a practice. It does not show permission. No WSG developer page publishing a third-party jobs API was found. Whether current ads include the employerÔÇÖs UEN is also unverified: a commercial scraper advertises UEN as a field, while a public notebookÔÇÖs extracted field list shows the company name and not a UEN. Those two community sources disagree, and neither is WSG.

**Three different contractor lists exist, and ÔÇ£mid-gradeÔÇØ is not an official term.**

| List | What it is | Open file | What a row is |
| --- | --- | --- | --- |
| CRS-registered contractors | BCAÔÇÖs registry for public-sector tendering and, from 1 June 2025, firms that hire construction S Pass or Work Permit holders. ([BCA CRS](https://www1.bca.gov.sg/growth-and-transformation/procurement/registration-of-built-environment-firms/contractors-registration-system-crs/), last updated 10 September 2026.) | [Listing of Registered Contractors](https://data.gov.sg/datasets/d_dcda79be4aded5f9e769b8e23ff69b47/view). About 24,000 rows. Columns include company, UEN, workhead, grade, expiry, address, telephone. Page states last updated 12 January 2026. | One registration. The same UEN appears on more than one row. 24,000 is not a company count. The explorer shows L1 as about 50.4% of rows. Unique-company count: unverified. |
| Licensed builders | Builders Licensing Scheme under the building-control rules. General Builder Class 1 may take projects of any value. Class 2 is capped at S$6 million. Minimum paid-up capital is S$300,000 for Class 1 and S$25,000 for Class 2. Licences last up to three years. ([BCA BLS](https://www1.bca.gov.sg/safety-and-standards/applications-and-licenses/builders-licensing-scheme-bls/), last updated 27 March 2026.) | [Listing of Licensed Builders](https://data.gov.sg/datasets/d_19573c579879be15623f2e1e3854926d/view). About 5,200 rows. Columns include company, UEN, class (GB1, GB2, specialist), expiry, address, telephone. Page states last updated 12 January 2026. | One licence class. One company can have several rows. |
| HDB renovation contractors | Must be on the Directory of Renovation Contractors to renovate an HDB flat. ([hdb.gov.sg DRC](https://www.hdb.gov.sg/business-partners/renovation-contractors/directory-of-renovation-contractors-drc), retrieved 22 October 2026.) | [Renovation contractors dataset](https://data.gov.sg/datasets/d_9973d2c119ed4dd1560aebf8f0829b86/view). About 2,700 rows. Columns include UEN, company, address, email, phone. Page states last updated 24 March 2026. | Looks like one row per listing. Unique-UEN count: unverified. |

BCAÔÇÖs tendering limits, last updated 16 June 2026, for 1 July 2026 to 30 June 2027: CW01/CW02 run A1 unlimited, A2 S$105m, B1 S$50m, B2 S$16m, C1 S$5m, C2 S$1.6m, C3 S$0.8m. CR and ME run L6 unlimited, L5 S$16m, L4 S$8m, L3 S$5m, L2 S$1.6m, L1 S$0.8m. ([BCA tendering limits](https://www1.bca.gov.sg/growth-and-transformation/procurement/registration-of-built-environment-firms/tendering-limits/crs-fm-and-sy-registries-tendering-limits/).) A practical ÔÇ£mid-grade and upÔÇØ rule, using that table rather than a made-up label, is CW at C1 and above and CR/ME at L3 and above (tendering limit at least S$5 million), and licensed builders at GB1. That cutoff is a recommendation, not a BCA category. HDBÔÇÖs directory has no grade column.

Both BCA files on data.gov.sg were dated 12 January 2026 when retrieved. That is nine months before this brief. The licence expressly does not promise timeliness.

**UEN enrichment from open data confirms identity and live/dead status. It does not give a full ACRA profile.**

ACRAÔÇÖs ÔÇ£Information on Corporate EntitiesÔÇØ collection is 27 alphabetical CSV files plus an ÔÇ£othersÔÇØ file, updated monthly, coverage January 1970 to October 2026. ACRA says a significant number of columns were removed because of section 12(2A) of the Companies Act for gazetted companies. ([data.gov.sg/collections/2/view](https://data.gov.sg/collections/2/view), retrieved 22 October 2026.) The published column legend on the ÔÇ£LÔÇØ file is UEN, issuance agency, entity name, entity type, business constitution, company type, PAF constitution, entity status, registration date, and UEN issue date. No registered address, officers, or SSIC appears in that legend. ([ÔÇ£LÔÇØ dataset](https://data.gov.sg/datasets/d_a2141adf93ec2a3c2ec2837b78d6d46e/view), page stated last updated 14 October 2026.) Whether every letter-file has the identical columns was not checked one by one.

BizFileÔÇÖs paid Entity Directory Search returns name, former names, UEN, status, registered address and primary SSIC, and deducts one API call per request. Registered address is not returned for ceased entities. It requires an API Marketplace login. ([bizfile.gov.sg Entity Directory Search](https://www.bizfile.gov.sg/apimarketplace/data-api/eiq/entity-directory-search), retrieved 22 October 2026.) ACRAÔÇÖs guide also describes a manual BizFile search by name or UEN. ([acra.gov.sg](https://www.acra.gov.sg/resources/guides-forms/using-bizfiles-search-functions/), retrieved 22 October 2026.)

GeBIZ on data.gov.sg is ÔÇ£Government Procurement via GeBIZ,ÔÇØ described as open tenders since FY2021. The visible columns are tender number, description, agency, award date, status, supplier name, and awarded amount. Sample rows are awards, including the status ÔÇ£Awarded to Suppliers.ÔÇØ No UEN column was visible. About 18,500 rows, page stated last updated 26 April 2026, coverage April 2021 to March 2026. ([data.gov.sg GeBIZ dataset](https://data.gov.sg/datasets/d_acde1106003906a75c3fa052592f2fcb/view).) Linking a supplier name to a UEN is name-matching, which is the weak case in the linkage literature above. Some supplier names are individuals; the open-data licence does not grant rights over personal data.

The HDB fileÔÇÖs email and phone columns include, in the published sample, webmail addresses and mobile-format numbers. Those values are not repeated here. They are a personal-data question under the licence and, depending on purpose, under the PDPA definition of business contact information.

## 4. Scope and architecture for one runner per lane

**In scope for v1**

- The contractor lane, built only from the three data.gov.sg files (CRS, licensed builders, HDB directory), plus the monthly ACRA entity files to confirm the official name and whether the entity is still live.
- A written grade rule: C1 and above for CW, L3 and above for CR/ME, GB1 for licensed builders. HDB listings have no grade, so they enter as a separate tag, not as ÔÇ£mid-grade.ÔÇØ
- One company, one row, keyed by UEN. Many registrations collapse onto that row. Each registration is kept as evidence (workhead, grade, expiry, source file, date the file was downloaded).
- A name-only queue for the rare row with a missing or conflicting UEN. A person decides. Nothing in that queue merges itself.
- Expiry: drop or park a registration when its expiry date has passed, or when the UEN is absent from the next download of that file. Keep the old evidence.
- The job lane as a watchlist, not a crawler. The runner records ads for accounting and bookkeeping roles that the firm is comfortable relying on, with the ad URL, the date seen, the employer name as printed, and the UEN only if it is printed on the ad. Re-check weekly. Park the lead when the ad is gone or older than a fixed window the owner chooses (30 days is a reasonable start; the right window is unverified).
- A short exclusion list for names that are employment agencies. The agency problem is the main community failure mode, and open ACRA files do not include SSIC to detect agencies automatically.
- Rank by a visible rule, not a model. Contractor lane: higher grade first, then soonest expiry, then ÔÇ£also on a second list.ÔÇØ Job lane: bookkeeping or accounts role first, then newest ad, then ÔÇ£ACRA status is live.ÔÇØ Show the points. Do not hide them.
- One work row per company per lane: targeted, researched, reached, replied, meeting. Plus last touch, next action, and next-action date. The control log is a weekly count of those five, by lane. The runner writes the row. The count is calculated.
- Human approval of every message stays outside this component. v1 collects and queues. It does not send.

**Out of scope for v1**

- A MyCareersFuture crawler, any undocumented backend, JobStreet, LinkedIn, or Indeed.
- Automatic sending, sequences, or a second tool that mails the list.
- Fuzzy auto-merge, Splink or dedupe as the system of record, and any learned score. Those tools earn their place only after UEN matching is done and a person is reviewing leftovers.
- Paid BizFile calls, officer and shareholder pulls, and bulk contact enrichment.
- GeBIZ name-matching. Useful later as a manual ÔÇ£this UEN also won a government jobÔÇØ check. A bad join creates false confidence.
- Harvesting emails or guessing addresses. The Spam Control ActÔÇÖs harvesting rule and the ÔÇ£published is not consentÔÇØ rule make this a legal design choice, not a feature to slip in.
- A CRM. The threads above are consistent: extra fields stop being filled, and the official system then lies.

**Simplest sound setup**

Use files for evidence and one small database for identity and status. Skip a CRM.

1. Each download is stored unchanged, with the file date in the name, and with the Open Data Licence attribution sentence stored next to it. These files are the evidence. They are not edited.
2. A load step reads a new file and writes observations: UEN, source, grade or ad, expiry, date seen. The same UEN from CRS, the builders file and HDB becomes one company with three evidence trails.
3. The company table holds UEN, official ACRA name, ACRA status, normalised name, and which lanes it sits in. Normalised name is the fallback key only when UEN is missing. Exact UEN match is the only automatic merge. This follows the statistical-agency practice that the identifier does the work and the name is the repair.
4. The runner never opens the 24,000-row file. The runner opens a filtered worklist of a few hundred rows. A Google Sheet (or an equivalent the owner already uses) is a sound interface for that worklist if it only has the status fields above. The sheet is a view. The files plus the database remain the record. A folder of spreadsheets as the only record will not survive the second monthly refresh, because ÔÇ£last seenÔÇØ and ÔÇ£same UEN, three sourcesÔÇØ will be done by hand.
5. Once a week the owner reads five numbers per lane. If the runner cannot update a row in under a minute, the row has too many fields.

SQLite is enough. A server database is not. A CRM becomes relevant only when more than one person must be stopped from editing the same company, or when message history itself must be kept. That is a later problem.

## Top 5 recommendations

1. Ship the contractor lane first, from the three open datasets, keyed by UEN, with the S$5 million / GB1 cutoff written on the worklist.
2. Keep the job lane manual until there is a written basis for automated use of MyCareersFuture. Store the ad link and the date. Treat ÔÇ£they are hiring an accounts personÔÇØ as a reason to look, not as proof they will outsource.
3. Merge automatically only on UEN. Send every name-only collision to the runner.
4. Give the runner five statuses, a next action and a date. Derive the control log from those. Do not add a CRM in v1.
5. Before any number or email from these files is used, have a Singapore solicitor look at business-contact-information, the Do Not Call exclusion, and the Spam Control Act against the actual message and the actual field. Store the licence attribution with every download.

## Three biggest risks

1. **The job lane can be both non-compliant and commercially wrong.** The employer terms prohibit caching and restrict access to the front-end interface, and no published third-party API was found. Separately, the academic evidence says job ads track hiring and performance, while a bookkeeping ad often means the firm is building the function itself, and community practice says many ÔÇ£employersÔÇØ on job boards are agencies.

2. **Identity and freshness will silently rot.** The BCA open files retrieved for this brief were dated 12 January 2026. CRS and licence rows are registrations, not companies. GeBIZ and any job ad without a printed UEN can only be joined on name, which is the match the linkage literature treats as error-prone. A wrong merge puts the wrong company in front of the runner, and a missed merge creates two pursuits of the same firm.

3. **The contact channel is regulated even when the company list is public.** A published address is not consent under the Spam Control Act. The Do Not Call exclusion is for a message to the organisation for the organisationÔÇÖs purposes, illustrated by PDPC with a business number taken from the company site. Webmail and mobile numbers in the HDB file, and personal numbers used to reach a director, can fall outside that picture. The open-data licence also withholds rights over personal data inside an otherwise reusable file.
