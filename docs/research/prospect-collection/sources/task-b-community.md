# Task B: community and GitHub evidence (as of 2026-10-22)

Coverage warning: community evidence found was thin. HN Algolia returned few relevant hits; WebSearch returned no Reddit threads at all (all Reddit-related queries returned vendor blogs). Nothing below should be read as Reddit consensus.

## Sources

| URL | Type | Date | Opened? |
|---|---|---|---|
| https://github.com/speedyapply/JobSpy | github | undated on page (4.5k stars, 897 forks, 388 commits) | yes (fetched) |
| https://community.clay.com/x/general/6h7njo1d9218/using-job-postings-as-buying-signals-workflow-tips | community (Clay forum) | 2026-07-09 | yes (fetched) |
| https://hn.algolia.com/api/v1/search?query=scraping%20leads&tags=story&hitsPerPage=15 | community (HN API listing) | query run 2026-10-22 | yes; titles only, threads not opened |
| https://hn.algolia.com/api/v1/search?query=job%20postings%20buying%20signal&hitsPerPage=10 | community (HN API) | query run 2026-10-22 | yes; HN item 47169551 (Nopp, 2026-02-26) and 44509603 (Dealmayker, 2025-07-09) are vendor Show HN posts |
| https://www.skool.com/systems-to-scale-9517/what-sending-600000-emails-taught-me-about-the-reality-of-cold-outreach | community (Skool post) | undated | no (search snippet only) |
| https://apify.com/samstorm/hiring-intent-lead-scraper | vendor | undated | no (snippet only) |
| https://apify.com/signalengine/reddit-hiring-monitor | vendor | undated | no (snippet only) |
| https://www.mapsleads.co/blog/crm-vs-spreadsheet-when-to-graduate | vendor blog | undated | no (snippet only) |
| https://www.nimble.com/blog/?p=42299 | vendor blog | undated | no (snippet only) |
| https://mintlify.wiki/speedyapply/JobSpy/troubleshooting | docs mirror | undated | no (snippet only) |
| https://pypi.org/project/python-jobspy/1.1.54 | github/pypi | undated | no (snippet only) |
| https://bouncezero.io/clay-alternatives-2026 | vendor blog | 2026 | no (snippet only) |

## Claims

| Claim | Excerpt (<15 words) | Source | Confidence |
|---|---|---|---|
| JobSpy is a widely used OSS job-board scraper, MIT, with CLI and MCP server | "4.5k stars", MIT-licensed | GitHub JobSpy | High |
| JobSpy covers LinkedIn, Indeed, Glassdoor, ZipRecruiter, Bayt, Naukri, BDJobs, HelloWork; not MyCareersFuture | site list in README | GitHub JobSpy | High |
| Job boards block aggressively; 429 on bursts | "aggressive about blocking" | GitHub JobSpy | High |
| About 1,000 results cap per search | "around 1,000 jobs per search" | GitHub JobSpy | Medium |
| LinkedIn rate-limits near page 10 on a single IP | "~10 pages (100 jobs)" | JobSpy troubleshooting mirror | Low (snippet) |
| Logged-in scraping raises account-ban exposure | "use authenticated scraping sparingly" | jobspy-js docs via search | Low (snippet) |
| Practitioners use hiring-for-a-role as proxy for current pain, dedupe to unique companies, then enrich | "proxy for who is dealing with pain" | Clay community post | Medium (one poster) |
| Keyword variants for role matching are the main precision problem | asks which variants "mostly return noise" | Clay community post | Medium |
| Dedupe step cost credits in Clay (paid tool artefact) | "losing credits" | Clay community reply | Low |
| Bought lists were over 60% dead, bounces hurt domain reputation | "more than sixty percent ... completely dead" | Skool post (snippet) | Low (anecdote) |
| Cold-email norms: bounce under 2%, complaints under 0.1% | thresholds cited | vendor blogs (snippets) | Low to medium |
| Spreadsheet adequate under about 500 active leads, under 3 open deals, 1-2 users | rule of thumb | MapsLeads (vendor) | Low |
| Main spreadsheet failure is unclear ownership / double-contact | "two people contacting one prospect" | vendor blogs | Low |
| Most "Clay alternative" content is vendor marketing; n8n is the only self-hosted option named | n8n self-hosted | BounceZero / fast.io (snippets) | Low |

## Recurring patterns
- Job ads are widely pitched as a buying signal, but nearly all of that is vendor marketing (Apify actors, Nopp, Dealmayker); practitioner validation of conversion is absent in what I found.
- The practical pipeline shape is: scrape postings, match role keywords, dedupe to company, enrich contact, outreach.
- Scraper blocking and rate limits are the universal operational complaint.
- Verify and suppress (hard bounces, unsubscribes, complaints) is the consistent deliverability advice.
- Spreadsheet is judged fine for small single-operator volume; ownership and duplication are the failure points.

## Counter-views and caveats
- Job-ad signal may be noisy: keyword choice decides precision (Clay poster).
- The one-person "scrape and verify yourself" story is an anecdote and sits on a community-sales platform.
- Vendors push CRM over spreadsheet; vendors of lead data push spreadsheets as sufficient; neither is neutral.
- Government open data (MyCareersFuture, BCA) lanes are not like LinkedIn scraping; ban stories may not transfer.

## Unknowns
- No Reddit threads retrieved (search tool returned none); r/sales, r/coldemail, r/Entrepreneur remain unchecked.
- No HN discussion on SQLite vs CRM for small teams, or on refresh cadence for lead lists.
- No GitHub repos found for DIY Clay-like pipelines beyond JobSpy; n8n templates not inspected.
- Nothing on MyCareersFuture scraping, its terms, or any API; nothing on Singapore PDPA/DNC for B2B outreach.
- JobSpy last-commit date and open issues not seen.
