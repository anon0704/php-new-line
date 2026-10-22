# Task A: academic and published sources (retrieved 2026-10-22)

"Opened" means the URL was fetched and read this session (WebFetch returns a summary of the page, not the full text).

## Sources

| # | Title | Author(s) | Year | URL | Type | Opened |
|---|---|---|---|---|---|---|
| 1 | Measuring Technology Adoption: What Can Job Ads Tell Us? (summary of WP 20-44 "Firm Technology Upgrading Through Emerging Work") | Atalay, Sarada (Philadelphia Fed) | 2021 (WP 2020) | https://www.philadelphiafed.org/the-economy/macroeconomics/measuring-technology-adoption-what-can-job-ads-tell-us | Central-bank research summary | Yes |
| 2 | Marydas et al., UNU-MERIT WP25.11 (online vacancies as technology-adoption proxy) | Marydas et al. | 2025 | https://cris.unu.edu/sites/cris.unu.edu/files/WP25.11_Marydas%20et%20al..pdf | Working paper | No (search snippet only) |
| 3 | Organizational Technology Ladders: Remote Work and Generative AI Adoption | not retrieved | date unverified | https://arxiv.org/pdf/2608.11626 | Preprint | No (search snippet only; ID/date unverified) |
| 4 | The relevance of lead prioritization: a B2B lead scoring model based on machine learning | González-Flores, Rubiano-Moreno, Sosa-Gómez | 2025 | https://pmc.ncbi.nlm.nih.gov/articles/PMC11925937/ | Peer-reviewed (Frontiers in AI 8:1554325) | Yes (first 100k of 156k chars) |
| 5 | A Survey of Blocking and Filtering Techniques for Entity Resolution | Papadakis, Skoutas, Thanos, Palpanas | 2019 (v4 2020) | https://arxiv.org/abs/1905.06167 | Survey (arXiv, abstract page) | Yes (abstract only) |
| 6 | Deep Entity Matching with Pre-Trained Language Models (Ditto) | Li, Li, Suhara, Doan, Tan | 2020 (VLDB 2021) | https://arxiv.org/abs/2004.00584 | Conference paper (arXiv, abstract page) | Yes (abstract only) |
| 7 | hiQ Labs v. LinkedIn (case summary) | Wikipedia | accessed 2026 | https://en.wikipedia.org/wiki/HiQ_Labs_v._LinkedIn | Secondary encyclopaedia | Yes |
| 8 | Ryanair: flying high at the CJEU (on C-30/14) | Kate Swaine, Gowling WLG | 2015 | https://gowlingwlg.com/en/insights-resources/articles/2015/ryanair-flying-high-at-the-cjeu | Law-firm commentary | Yes |
| 9 | Web Scraping for Research: Legal, Ethical, Institutional, and Scientific Considerations | Brown, Gruen, Maldoff, Messing, Sanderson, Zimmer | 2024 | https://arxiv.org/abs/2410.23432 | Working paper (not peer reviewed), abstract page | Yes (abstract); body claims via search snippets only |

Not opened: the CURIA judgment text for C-30/14 (redirect, not followed), and the hiQ Ninth Circuit opinions themselves.

## Claim table

| Claim | Short excerpt | Source | Confidence |
|---|---|---|---|
| Job ads can signal a firm's intent to pursue advanced work, and firms posting newer-vintage ads grow faster | "firms' intent to pursue technologically advanced work" | 1 | Medium (correlational; newspaper ads 1940-2000, not online ads) |
| Online job-post skill demand is used as a proxy for technology adoption | not opened | 2 | Low (snippet only) |
| Posting counts proxy hiring demand rather than actual hires | not opened | 3 | Low (snippet only) |
| Gradient boosting best of 15 classifiers for B2B lead scoring; lead source most influential | "Gradient Boosting Classifier" (AUC 0.9891 reported) | 4 | Medium (one SME's CRM, 16,600 records, imbalanced; conversion outcomes not yet validated) |
| Lead source and status fields drive scores; scoring needs a CRM with outcome history | feature importance: lead source first | 4 | Medium |
| Entity resolution at scale uses blocking and filtering to avoid comparing all pairs | "blocking, filtering, and hybrid techniques" | 5 | High (survey) |
| Transformer-based matching reached 96.5% F1 on a company-records match (789K vs 412K) | "96.5% F1" | 6 | Medium (needs labelled data; abstract only) |
| hiQ won a preliminary injunction on scraping public profiles; Ninth Circuit affirmed 2019 and 2022 | "Affirmed the preliminary injunction" | 7 | Medium (secondary source) |
| hiQ was later found in breach of LinkedIn's User Agreement and settled (Nov 2022) | "breached LinkedIn's User Agreement" | 7 | Medium |
| Van Buren (2021) narrowed CFAA "exceeds authorized access"; SCOTUS vacated and remanded hiQ | "in light of Van Buren" | 7 | Medium |
| EU: unprotected databases can still be restricted by contract terms | "contractual clauses concerning the conditions of use" | 8 (CJEU C-30/14, 15 Jan 2015) | Medium-High (commentary; judgment not opened) |
| A terms-of-service breach alone did not create CFAA criminal liability without bypassing technical controls (Sandvig v Barr) | via search snippet | 9 | Low-Medium (snippet only) |

## Counter-evidence and cautions

- Job-ad signal evidence is macro or firm-performance level and historical (1); none retrieved tests job ads as a predictor of buying a specific service such as accounting. Vendor claims (TheirStack, LinkUp, Autobound) surfaced in search were not opened and are commercial.
- The lead-scoring paper's near-0.98 accuracy comes from a single firm with inbound CRM data and lead-source features; a cold-outreach list has no such history, so it does not transfer directly. A separate Nova de Lisboa thesis (snippet only) reports that accurate models are not always profitable.
- hiQ did not make scraping safe: it was an early-stage injunction, and the final outcome was a contract-breach finding and settlement. Contract and terms-of-service risk persists (7, 8).
- hiQ and Sandvig are US law. Ryanair is EU law. None of this is Singapore law.

## Unknowns (not found or not opened)

- Singapore law: PDPA treatment of publicly available personal data, Computer Misuse Act, Copyright Act computational-analysis exception, and terms of the job boards and BCA open data licence. No Singapore source was retrieved.
- Peer-reviewed evidence that hiring signals predict B2B purchases (as opposed to technology adoption). Not found.
- Full text of items 2, 3 and the CURIA judgment; the arXiv ID/date for item 3 should be verified before citing.
- Entity resolution specific to Singapore UEN or ACRA name normalisation: no academic source found.
- Academic evidence on lead prioritisation specifically for very small teams with no outcome data (cold start): not found.
