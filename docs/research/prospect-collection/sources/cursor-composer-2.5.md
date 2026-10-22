# Prospect collection research brief (as of 2026-10-22)

Context: Paul Hype Page is building a human-in-the-loop prospect collection layer for agent-assisted outreach (no auto-send). This brief synthesises published research, community practice, and Singapore-specific rules, with a URL and source date on each factual claim. Items not verified from primary sources are marked **unverified**.

---

## 1. Academic and published research

### Job postings / hiring as B2B buying or intent signal

Peer-reviewed work treats **online job postings as forward-looking firm disclosures**, not as a direct ÔÇ£purchase intentÔÇØ meter for every product category.

- Gutierrez, Lourie, Nekrasov & Shevlin find that **changes in the volume of online job postings are positively associated with future performance**, stronger when postings likely reflect **growth hiring rather than replacement**, and that **investors react positively** to posting changes (paper dated 16 July 2019; revised 24 August 2020): https://papers.ssrn.com/sol3/papers.cfm?abstract_id=3342669  
- Job-ad analysis is an established method in purchasing/HR research: Stek et al. note that analysing job ads is ÔÇ£a well-established form of inquiry in skills researchÔÇØ because requirements are stated by the hiring firm (published 1 January 2022): https://doi.org/10.1504/ijpm.2022.122552  
- Kl├®zl et al. use thematic analysis of **432 purchasing job postings** to infer required skills and traits (published 1 January 2018): http://diva-portal.org/smash/record.jsf?pid=diva2%3A1356592  

**Implication for your lanes:** An **accounting/bookkeeping** ad is a **role-specific structural signal** (function, seniority, tools, timing) analogous to purchasing-job-ad research, but **whether it predicts near-term purchase of outsourced accounting services is not established in the papers above** ÔÇö that link is **unverified** in peer-reviewed literature and is mainly argued in practitioner ÔÇ£hiring intentÔÇØ content (e.g. BitscaleÔÇÖs hiring-pattern guide, undated on page): https://docs.bitscale.ai/academy/signal-intelligence/hiring-patterns  

Practitioner data products emphasise **velocity, clustering, decay, and normalisation by firm size** rather than raw posting count (blog undated; signals described with base-rate statistics): https://jobspipe.dev/blog/buying-signals  

### Lead generation from public / open data

- Gottfried, Hartmann & Yates show OGD can support **business intelligence and market-opportunity identification** via topic modelling and visualisation (published 18 March 2021): https://doi.org/10.3390/jtaer16040059  
- JanssonÔÇÖs thesis on an advertising agency describes OGD use cases including **enrichment with client data** and B2B-oriented applications (thesis in repository; metadata present on Theseus): http://theseus.fi/handle/10024/161306  
- Zuiderwijk, Janssen & Davis propose **business-model archetypes** (enablers, facilitators, integrators) for commercial OGD reuse from a sample of 500 US firms (published 27 October 2014): https://doi.org/10.1145/2691195.2691273  
- Borzacchiello & Craglia identify **accessibility, usability, and interaction barriers** in commercial OGD use via firm interviews (published 1 March 2016): https://doi.org/10.1145/2910019.2910078  

**Implication:** Your **bca-contractors** lane aligns with published OGD-for-BI patterns; **job-portals** lane is closer to **web-derived commercial intelligence**, where barriers and licence/terms matter more than statistical novelty.

### Entity resolution and record linkage (company records)

- **Entity resolution** merges duplicate tuples; **record linkage** links related records across relations (survey published 7 January 2015): https://doi.org/10.58729/1941-6687.1324  
- Winkler surveys **parsing/standardisation, blocking, probabilistic linkage, and error adjustment** (published 18 August 2014): https://doi.org/10.1002/wics.1317  
- Papadakis & Skoutas survey **blocking and filtering** to scale ER (published 20 March 2020): https://dl.acm.org/doi/10.1145/3377455  
- Bakhtouchi surveys **reference reconciliation** (instance-level) and **data fusion** (attribute-level) (accepted 3 July 2019): https://www.emerald.com/aci/article/18/3-4/182/6033/Data-reconciliation-and-fusion-methods-a-survey  
- A 2024 review covers ER across statistics, CS, and applications including **absence of unique identifiers** (PMC article; **publication date on PMC not confirmed in this search** ÔÇö treat year as bibliographic only): https://pmc.ncbi.nlm.nih.gov/articles/PMC11636688/  

**Implication for UEN-first identity:** Use UEN as **hard key** when present; fall back to **normalised legal name + postcode** with blocking; keep **source rows immutable** and link to a golden `company_id` (fusion at attribute level, not destructive merge of evidence).

### Lead scoring and prioritisation for small teams

Published marketing literature stresses **fit + behaviour**, sales input, and avoiding one-size-fits-all models (Adobe guide PDF; **document date not extracted in this search**): https://business.adobe.com/content/dam/dx/us/en/resources/guides/lead-scoring/lead-scoring.pdf  

For small teams, **transparent rules** beat opaque models in practice write-ups: separate **fit** (ICP) from **intent** (trigger freshness), cap fields, and **calibrate bands to rep capacity** (Bitrix24 article, **no formal publication date on page**): https://www.bitrix24.com/articles/lead-scoring-without-guesswork-build-rules-trust.php  

HubSpotÔÇÖs classic method: pick attributes of **won** deals, assign points, compare close rates by attribute (**evergreen blog; no single ÔÇ£as ofÔÇØ date verified**): https://blog.hubspot.com/marketing/lead-scoring-instructions  

**Implication for Paul Hype Page:** Score **trigger recency**, **role match** (accounting/bookkeeping), **firmographics** (entity type, SSIC if available), and **lane-specific boosters** (BCA grade/workhead). Re-score on refresh; decay closed job ads.

### Legality and ethics of web scraping

- Fiesler, Beard & Keegan (ICWSM 2020) find TOS anti-scraping clauses are **common, ambiguous, and context-poor**; ethics should not reduce to a TOS checkbox (ICWSM 2020 proceedings): https://ojs.aaai.org/index.php/ICWSM/article/download/7290/7144/10520  
- Brown et al. frame scraping for research across **contract, copyright, CFAA-style computer misuse, privacy** (posted 19 December 2024): https://arxiv.org/html/2410.23432v2/  
- An Australian systematic review discusses **robots.txt, ToS enforceability (click-wrap vs browse-wrap), and server harm** (published 5 October 2023): https://academic.oup.com/ijlit/article/31/3/186/7289618  
- A Communications of the ACM piece describes a **mid-2000sÔÇômid-2020s compromise**: scraping public pages is often permitted, but **not** server abuse or ignoring copyright; **robots.txt** as social contract (**article DOI 10.1145/3775063; publication date not verified in this search**): https://dl.acm.org/doi/abs/10.1145/3775063  

**Singapore-specific scraping case law:** **unverified** in this search; treat MyCareersFuture and other portals as **contract + PDPA + technical limits**, not ÔÇ£public = free for bulk reuse.ÔÇØ

---

## 2. Community practice (HN, GitHub, Reddit)

### Job ads as a sales trigger

- Commercial and template workflows treat **HN ÔÇ£Who is hiring?ÔÇØ** as a **growth/hiring trigger**, parsing top-level posts into structured leads (Apify actor README describes tiers and fields; page **undated**): https://apify.com/scrapemint/hn-hiring-company-leads  
- n8n template: Algolia ÔåÆ HN Firebase API ÔåÆ LLM structuring ÔåÆ Airtable (**workflow listing; date on n8n not verified**): https://n8n.io/workflows/16634-scrape-hacker-news-hiring-threads-with-openai-gpt-4o-mini-and-airtable/  
- General Input prompt (published **15 June 2026** per page metadata): monthly thread ÔåÆ ICP filter ÔåÆ HubSpot dedupe by domain: https://www.generalinput.com/prompts/turn-hacker-news-who-is-hiring-into-hubspot-leads  

**Caveat from HN itself:** Postings may signal **investor optics or resume collection**, not active hiring (thread **1 October 2024**): https://news.ycombinator.com/item?id=41714672  
Long-lived listings may still be legitimate for **continuous hiring** (discussion on HN; **exact story date not verified in snippet**): https://news.ycombinator.com/item?id=49818698  

**Implication:** Treat **posting date, repost, and close status** as first-class; down-rank stale or ambiguous ads.

### Open-source lead pipelines

- **RedditRadar** (GitHub): fetch ÔåÆ store posts ÔåÆ score ÔåÆ pipeline stages NEWÔåÆARCHIVED; **upsert by `redditId`** (repo README; **commit date not cited**): https://github.com/devravik/RedditRadar  
- **delta-engage `normalize.py`**: exact dedup on `(platform, raw_id)` and URL; optional **Jaccard ÔëÑ 0.82** collapse for same-author near-dupes: https://github.com/newan2001/delta-engage/blob/main/scripts/normalize.py  
- **reddit-outreach-bot**: Redis TTL dedup for outreach IDs (**illustrates dedup pattern; not a recommendation to automate outreach**): https://github.com/heyrapto/reddit-outreach-bot  

### Deduplication and refresh

Community pattern: **immutable raw ingest** + **deterministic normalise** + **idempotent upsert** + **time-based decay** (RedditRadar upserts; delta-engage normalize; jobspipe decay fields described in practitioner blog above).

### Small teams without a big CRM

- Rework guide: spreadsheets suffice for **1ÔÇô3 people** and **~50ÔÇô75 active deals** if process is linear (**guide page; date not verified**): https://resources.rework.com/guides/choosing-software/crm-vs-spreadsheet  
- StackPilot: spreadsheet breaks when **duplicates, missed follow-ups, unclear ownership** (**article date not verified**): https://www.stackpilot.co.uk/resources/crm-vs-spreadsheet-small-business/  
- Reddit r/CRMSoftware (**21 September 2026**): teams revert to sheets because CRMs need an **owner** and flexible schema: https://www.reddit.com/r/CRMSoftware/comments/1wm6gml/why_do_small_teams_buy_a_crm_then_go_back_to/  
- Lilach Bullock: **cut custom fields** (~11 not 42) to restore adoption (**article date not verified**): https://www.lilachbullock.com/how-to-use-crm-software-effectively-small-team/  

### Common failures and regrets

| Failure mode | Source |
|--------------|--------|
| Stale job signal / ÔÇ£pretend hiringÔÇØ | HN 1 Oct 2024: https://news.ycombinator.com/item?id=41714672 |
| CRM over-configuration ÔåÆ abandonment | Reddit 21 Sep 2026; Bullock article above |
| Duplicate leads across sources | delta-engage normalize pattern |
| Scraping without ToS/legal review | Fiesler et al. 2020; Brown et al. 2024 |
| MyCareersFuture: third-party API/scraping vs terms | See ┬º3 |

---

## 3. Singapore specifics

### PDPA, DNC, and B2B outreach

**Do Not Call (phone/SMS/fax to Singapore numbers):**

- PDPC guidelines: messages to an **organisation for that organisationÔÇÖs purposes** are **excluded** from DNC (example: B2B product for company use) (guidelines **1 February 2021**): https://www.pdpc.gov.sg/-/media/Files/PDPC/PDF-Files/Advisory-Guidelines/Advisory-Guidelines-on-the-DNC-Provisions-1-Feb-2021.pdf  
- PDPC press release (**July 2014**): **B2B telemarketing without DNC check** was the adopted balanced position; businesses may still register numbers: https://www.pdpc.gov.sg/news-and-events/press-room/2014/07/balanced-position-on-including-business-numbers-in-do-not-call-registry  

**Data protection:**

- **Business contact information** (work email, business phone, title, etc., not given solely for personal purposes) is **outside the Data Protection Provisions** (guidelines **17 May 2022**): https://www.pdpc.gov.sg/-/media/Files/PDPC/PDF-Files/Advisory-Guidelines/AG-on-Key-Concepts/Advisory-Guidelines-on-Key-Concepts-in-the-PDPA-17-May-2022.pdf  
- Baker McKenzie handbook notes B2B marketing is **not covered** by PDPA in the same way, and business contact information exclusion (**last review 15 January 2025**): https://resourcehub.bakermckenzie.com/en/resources/global-data-and-cyber-handbook/asia-pacific/singapore/topics/cookies-online-tracking-and-direct-marketing  

**Practical B2B nuance (commentary, not PDPC primary text):** sole-proprietor **personal mobiles** and mixed consumer offers break the B2B exclusion (FYAdvisers blog; references April 2026 guideline revision ÔÇö **verify against current PDPC PDF before relying**): https://www.fyadvisers.com/blog/b2b-outreach-pdpa-dnc-singapore/  

**Email:**

- Bulk commercial email falls under **Spam Control Act 2007**, not PDPC DNC (PDPC spam page): https://www.pdpc.gov.sg/complaints-and-reviews/before-you-lodge-a-complaint-with-us-3/spam  
- **Unsubscribe** and **10 business days** to stop after unsubscribe (Schedule 2, statute): https://laws.sg/legislation/spam-control-act-2007/schedule-2  
- Publishing an email address **does not** equal consent to marketing (SCA s.5(2)): https://sso.agc.gov.sg/Act/SCA2007  
- MDDI explains **DNC vs SCA** split and civil enforcement for SCA (**page date not verified**): https://www.mddi.gov.sg/newsroom/marcomms-and-spam-control-act/  

**Address harvesting:** DNC guidelines prohibit numbers obtained via **address-harvesting software** or dictionary attacks (Key Concepts PDF **17 May 2022**, cross-referenced in guidelines).

### Singapore Open Data Licence

- **Commercial use allowed** with **attribution** and link to licence v1.0; **no personal data** in licensed datasets; **as-is** disclaimer and **indemnity** (licence page on data.gov.sg; **page does not show a single ÔÇ£last updatedÔÇØ date**): https://data.gov.sg/open-data-licence  

### MyCareersFuture terms and API

**Access model:**

- FAQs: **browse/search without Singpass**; Singpass to apply (**FAQ PDF on static.mycareersfuture.gov.sg; PDF version date not verified in this search**): https://static.mycareersfuture.gov.sg/docs/mycareersfuture_sg_user_faqs.pdf  
- ask.gov.sg WSG answer (**updated ÔÇ£3y agoÔÇØ per page; absolute date not shown**): https://ask.gov.sg/wsg/questions/clp9j4c1p0037azywcjj4xd8n  

**Employer Terms of Use (binding for employers; indicative for permitted use of the service):**

- Prohibits using **software to post jobs**; access only via **front-end UI** (employer terms page; **revision date not shown on fetched page**): https://employer.mycareersfuture.gov.sg/terms-of-use  
- Restricts **collection/use of usersÔÇÖ personal information** from the site except for communications related to **your own job postings** (same URL, ┬º5).  

**Public API:**

- Third-party tools document `api.mycareersfuture.gov.sg` search/detail endpoints (e.g. Apify README; **not an official WSG API programme page**): https://apify.com/jobsapi/mycareersfuture-jobs-search-scraper/api/openapi  
- **Official public API documentation and explicit permission for systematic third-party collection: unverified.**  
- Jobseeker terms URL returned no substantive text in search fetch: https://www.mycareersfuture.gov.sg/terms-of-use ÔÇö **automated-access clauses for jobseekers: unverified**; rely on employer terms + PDPA for conservative design.

**Risk posture:** Prefer **low-rate, evidence-preserving** collection of **employer/company fields published on listings**; do not harvest **applicant PII**; get **legal review** before production scraping.

### Enrichment by UEN (ACRA, GeBIZ, data.gov.sg)

| Source | Use | Citation |
|--------|-----|----------|
| UEN registry (collection 1) | Stable ID, issuance agencies | https://data.gov.sg/collections/1/view |
| Entities Registered with ACRA | UEN, name, status, type, address (monthly; **last updated 14 Oct 2026** on dataset page) | https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view |
| ACRA corporate entities (collection 2, 27 letter files) | Richer firmographics; monthly | https://data.gov.sg/collections/2/view |
| BCA registered contractors | UEN, workhead, **grade**, expiry, phone (**last updated 12 Jan 2026**) | https://data.gov.sg/datasets/d_dcda79be4aded5f9e769b8e23ff69b47/view |
| BCA licensed builders | GB1/GB2, specialist classes (**dataset page on data.gov.sg**) | https://data.gov.sg/datasets?agencies=Building+and+Construction+Authority+%28BCA%29&resultId=d_19573c579879be15623f2e1e3854926d |
| HDB renovation contractors | UEN, contact, directory ref (**last updated 24 Mar 2026**) | https://data.gov.sg/datasets/d_9973d2c119ed4dd1560aebf8f0829b86/view |
| GeBIZ procurement awards | Supplier **name** (UEN not in sample columns); tender context (**last updated 26 Apr 2026**) | https://data.gov.sg/datasets/d_acde1106003906a75c3fa052592f2fcb/view |
| data.gov.sg datastore API | `datastore_search`, filters | https://guide.data.gov.sg/developer-guide/dataset-apis/search-and-filter-within-dataset |
| Bizfile Entity Directory Search API | Live ACRA search by UEN/name; **token required, paid per call** | https://www.bizfile.gov.sg/apimarketplace/data-api/eiq/entity-directory-search |

**GeBIZ** live opportunities are on the portal (**page shows opportunity count; dynamic**): https://www.gebiz.gov.sg/ptn/opportunity  

---

## 4. V1 scope, out of scope, and architecture (non-technical owner, one runner per lane)

### In scope for v1

1. **Two ingest lanes** with shared company spine:
   - **job-portals:** MyCareersFuture (or agreed subset) queries for accounting/bookkeeping-related titles; store **job_id**, employer UEN when published, posting/closing dates, URL, raw JSON/HTML hash.
   - **bca-contractors:** Scheduled download/API of BCA contractors + licensed builders + HDB DRC; filter **mid-grade and up** by your grade/class rules; attach workhead/class metadata.

2. **Identity:** `company_key = UEN` if valid; else `normalised_name + postal_code` with manual review queue for collisions.

3. **Dedup:** Upsert prospects on `(lane, source_native_id)`; merge to `company_id` on UEN; cross-lane dedup on UEN only in v1.

4. **Evidence:** Append-only `source_observations` (never overwrite raw pulls).

5. **Refresh & expiry:** Job lane: re-fetch weekly; mark **expired** when closing date passed or job 404; BCA lane: monthly sync; flag **grade expiry** before `expiry_date`.

6. **Ranking:** Simple **fit + freshness** score (no ML); sorted work queue per lane.

7. **Control log:** One row per lane per week (or rolling): `targeted, researched, reached, replied, meetings` ÔÇö manual or one-click increment.

8. **Handoff to outreach:** Export **approved-ready** CSV/JSON for the agent; human approves every message outside this component.

### Out of scope for v1

- Autonomous sending (email/WhatsApp/LinkedIn).
- Full CRM (activities, email sync, forecasting).
- Predictive ML lead scoring.
- Aggressive contact enrichment (Apollo-style) or personal mobile discovery from social.
- Real-time MyCareersFuture streaming; multi-country job boards.
- Automated DNC checking for **consumer** numbers (only needed if you contact personal mobiles).
- GeBIZ tender monitoring as a third lane (optional v2; supplier-name matching to UEN is messy).

### Simplest sound architecture

```mermaid
flowchart LR
  subgraph ingest [Ingest per lane]
    MCF[job-portals fetcher]
    BCA[bca-contractors sync]
  end
  subgraph store [System of record]
    DB[(SQLite or Postgres)]
    RAW[raw files / object store]
  end
  subgraph work [Human + agent]
    Q[ranked queue view]
    LOG[lane control log]
    OUT[export for approved outreach]
  end
  MCF --> RAW
  BCA --> RAW
  RAW --> DB
  DB --> Q
  Q --> LOG
  Q --> OUT
```

| Layer | Recommendation | Why |
|--------|----------------|-----|
| **Raw evidence** | Files (JSON/CSV) + checksum | Audit, PDPA/evidence, replay |
| **Structured data** | **SQLite** (single machine) or **Postgres** if shared | Dedup, UEN keys, refresh jobs |
| **Control log & weekly metrics** | Same DB table **or** one Google Sheet tab per lane | Owner-visible; avoid CRM setup tax (Reddit 21 Sep 2026 pattern) |
| **CRM** | **Not v1** unless you already live in HubSpot/Pipedrive | Spreadsheets + DB beat abandoned CRM (community consensus above) |

**Operator model:** One **lane runner** owns ingest health + queue hygiene; owner approves outreach and updates control log tallies.

---

## Top 5 recommendations

1. **Anchor everything on UEN** and join to ACRA open data (collection 1/2) before any outreach research (https://data.gov.sg/collections/1/view, dataset updated **14 Oct 2026**).  
2. **Build bca-contractors on data.gov.sg only** for v1 (BCA + HDB datasets, Open Data Licence attribution) ÔÇö lower legal friction than job-portal scraping (https://data.gov.sg/open-data-licence).  
3. **Treat job ads as perishable triggers** with explicit decay and close detection; down-rank stale posts (HN caution, **1 Oct 2024**).  
4. **Keep scoring rules on one page** (fit + freshness + grade); calibrate queue size to **one runnerÔÇÖs weekly capacity** (Bitrix24 / HubSpot practice above).  
5. **Separate compliance paths:** B2B work contacts + Spam Control Act unsubscribe for email; DNC check if you ever use **personal** Singapore mobile numbers (PDPC **1 Feb 2021** DNC guidelines; SCA **2007**).

---

## Three biggest risks

1. **Terms-of-use and PDPA on MyCareersFuture** ÔÇö employer terms restrict automated access and misuse of personal data (https://employer.mycareersfuture.gov.sg/terms-of-use); combined with scraping ethics literature (Fiesler 2020; Brown 2024), this is the **highest legal/operational** risk for the job-portals lane.  
2. **Signal quality** ÔÇö job postings may reflect **signalling, not buying** (HN **1 Oct 2024**); without freshness and role precision, outreach feels generic and wastes partner time.  
3. **Identity errors** ÔÇö duplicate companies or wrong UEN linkage poison dedup and outreach; ER literature stresses blocking, evidence preservation, and human review for ambiguous matches (Papadakis & Skoutas **20 March 2020**).

---

**Research method note:** Web search and primary pages/PDFs as of **2026-10-22**. No legal advice; confirm MyCareersFuture approach and outreach copy with Singapore counsel before scale.
