# Task C: Singapore compliance and UEN enrichment sources

Research as of 2026-10-22. This is research, not legal advice. Get a PDPA-qualified lawyer's view before launch.

Method note: WebFetch returns a model summary of a page, not verbatim text. Only the DNC guidelines PDF was read as full text (via pdftotext). Pages marked "snippet" were seen only in search results and not opened.

## Sources
| # | URL | Official | Date | Retrieved |
|---|-----|----------|------|-----------|
| S1 | https://www.pdpc.gov.sg/-/media/files/pdpc/pdf-files/advisory-guidelines/advisory-guidelines-on-the-dnc-provisions-1-feb-2021.pdf | Yes (PDPC) | revised 1 Feb 2021 (search result also shows other versions; a newer revision may exist) | Full text |
| S2 | https://pdpc.gov.sg/Overview-of-PDPA/Do-Not-Call-Registry/Business-Owner/Do-Not-Call-Registry-and-Your-Business | Yes | undated | Opened; body answers not returned. Statement "includes business numbers" is from search snippet |
| S3 | https://data.gov.sg/open-data-licence | Yes | v1.0 | Opened (summary) |
| S4 | https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view (Entities Registered with ACRA) | Yes | page showed updated 14 Oct 2026 | Opened |
| S5 | https://data.gov.sg/datasets/d_dcda79be4aded5f9e769b8e23ff69b47/view (BCA Listing of Registered Contractors) | Yes | updated 12 Jan 2026 | Opened |
| S6 | https://data.gov.sg/datasets/d_acde1106003906a75c3fa052592f2fcb/view (Government Procurement via GeBIZ, MOF) | Yes | updated 26 Apr 2026 | Opened |
| S7 | https://www.mycareersfuture.gov.sg/terms-of-use and https://employer.mycareersfuture.gov.sg/terms-of-use | Yes (WSG) | undated | Fetch returned no body (JS site). Employer-terms clause seen only in search snippet |
| S8 | https://pdpc.gov.sg/news-and-events/press-room/2016/06/blanket-ban-on-b2b-marketing-messages-may-hinder-legitimate-business-activity | Yes | 2016-06 | 404 on fetch; snippet only |
| S9 | https://sso.agc.gov.sg/Act/PDPA2012 | Yes | n/a | 403 on fetch; not read |
| S10 | https://www1.bca.gov.sg/growth-and-transformation/procurement/registration-of-built-environment-firms/list-of-firms-registered-in-pspc-crs-fmsy-registries/ | Yes | n/a | Snippet only |

Not reached: api.mycareersfuture.gov.sg documentation, Bizfile, acra.gov.sg terms, PDPC enforcement list, data.gov.sg API/rate-limit docs.

## Claim table
| Claim | Excerpt | Source | Confidence |
|---|---|---|---|
| DNC Eighth Schedule excludes messages to an organisation for its own purposes (B2B) | "any message sent to an organisation other than an individual acting in a personal or domestic capacity" | S1 para 1(g), p.19 | High |
| Worked example: call to a company HR manager's published business line about a product for company use is not a specified message | "not a specified message for the purposes of the DNC Provisions" | S1 p.20 | High |
| The exclusion is lost if the pitch turns personal | "would not be able to rely on this exception" | S1 p.20 | High |
| Business numbers on the DNC register are covered for non-B2B messages | "includes business numbers" (paraphrase) | S2 snippet | Medium |
| Sole proprietor mobile numbers: not addressed in the text read | no excerpt (searched "sole propriet" in S1: no hits) | S1 | Gap |
| Open Data Licence permits commercial use and modification | "commercially or non-commercially" | S3 | High |
| Attribution required: visible notice naming source and linking licence | paraphrase | S3 | High |
| Licence gives no rights over personal data in a dataset | paraphrase | S3 | High |
| No implied agency endorsement; data "as is" | paraphrase | S3 | High |
| ACRA entities dataset: monthly update, day 16; fields UEN, status, name, entity type, issue date, street, postal code; ~2.1M rows | Update "Monthly, on day 16" (summary) | S4 | High |
| ACRA dataset has no phone, email, officer or SSIC fields | 8 fields listed | S4 | High (for this dataset) |
| BCA registered contractors: 12 fields incl. UEN, workhead, grade, expiry, address, Tel No; ~24K rows; update frequency not stated | field list | S5 | High; frequency unknown |
| GeBIZ dataset: tender no, agency, award date, supplier name, awarded amount; ~18.5K rows; update frequency not stated; supplier name only, no UEN | field list | S6 | High; no UEN is inferred from the field list |
| Employer terms bar software-posting of jobs and require front-end UI use | paraphrase of snippet | S7 | Low (unopened) |

## Clearly allowed (subject to the caveats below)
- Download and use the ACRA, BCA and GeBIZ open datasets commercially, with attribution and no endorsement claim (S3-S6).
- B2B outreach by company to company, using the company's published business contact, for the company's own purposes, falls outside the DNC definition of specified message (S1).
- Join datasets on UEN: ACRA and BCA carry UEN (S4, S5).

## Clearly not
- Implying government endorsement of the firm or its outreach (S3).
- Treating the Open Data Licence as granting rights over personal data in a dataset (S3).
- Mixing personal pitches into a B2B contact (S1 example).

## Grey (needs a lawyer or written confirmation)
- Sole proprietor and individual numbers (especially mobiles): the exclusion turns on the recipient being an organisation and the message being for the organisation's purpose. Sole proprietors are legally the individual. S1 gave no explicit rule. Treat as DNC-checkable until confirmed.
- Whether PDPA data-protection obligations apply to scraped business contact information. The "business contact information" exclusion is in the PDPA (S9, not read). The search snippet said the DNC provisions still apply to such numbers.
- Job-ad lane: the S1 text says a message promoting only an employment opportunity is not a specified message. This is the reverse of the firm's case (it is selling a service). Do not rely on it.
- MyCareersFuture scraping: no terms text and no official data feed or rate limit were retrieved. Third-party Apify actors scrape the public search API, which shows it is technically reachable but does not show permission (search snippets only). Treat as not permitted until WSG confirms in writing; ask WSG or look for a government job-data feed.
- BCA Tel No: may be a business line or a sole proprietor's personal number. Apply the sole proprietor caveat.
- Open data being public does not itself exempt use of any personal data in it.

## Unknowns
- Current text of PDPA "business contact information" (s2) and exclusion (s4(5)) (SSO blocked).
- Latest DNC guidelines revision after Feb 2021, and any PDPC decision on cold B2B messaging. A PDPC-restricted search found none, but the enforcement list was not read.
- Whether S8 (2016) is still current policy; unverified.
- Full MCF terms (individual and employer), robots.txt, API rate limits, any official feed.
- Update frequency of BCA and GeBIZ datasets; whether GeBIZ includes UEN anywhere; whether BCA includes all workheads or only CRS.
- Bizfile terms and fees for paid officer or financial data; ACRA API availability.
- data.gov.sg API rate limits and key requirement.
- Email outreach rules under the Spam Control Act were not covered.
