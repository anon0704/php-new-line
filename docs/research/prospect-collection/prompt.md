Research brief (as of 2026-10-22). Use web search. Cite a URL and date for every claim; mark anything you could not verify as unverified. Do not invent sources.

Context: a small Singapore accounting firm (Paul Hype Page) is building, from scratch, a "prospect collection" component for an agent-assisted outreach engine. A human approves every message; nothing is sent automatically. The component must: collect companies from public sources, give each a stable identity (Singapore UEN first, then normalised company name), deduplicate across sources and across lanes, keep the source evidence, refresh and expire stale leads, rank which to work first, and hold a simple control log (per lane: how many targeted, how many researched, reached, replied, meetings). Two lead lanes:
- job-portals: Singapore employers advertising accounting/bookkeeping hires (for example on MyCareersFuture), any sector. The job ad is the trigger.
- bca-contractors: Building and Construction Authority registered contractors, HDB renovation contractors and BCA licensed builders, from data.gov.sg open datasets, mid-grade and up.

Questions:
1. Academic and published research: job postings / hiring as a B2B buying or intent signal; lead generation from public data; entity resolution and record linkage for company records; lead scoring and prioritisation for small teams; the legality and ethics of web scraping.
2. Community practice (Hacker News, GitHub, Reddit): job-ad scraping as a sales trigger; open-source lead pipelines; deduplication and refresh; how small teams track pipeline status without a big CRM; common failures and regrets.
3. Singapore specifics: PDPA and the Do Not Call registry for B2B outreach (including business contact information exclusions); Singapore Open Data Licence terms; MyCareersFuture terms of use and its public API; sources to enrich a company by UEN (ACRA, GeBIZ, data.gov.sg).
4. For a non-technical owner with one runner per lane: what belongs in scope for v1, what is out of scope, and the simplest sound architecture (files vs database vs CRM).

Answer in sections matching the four questions, then a short list of your top 5 recommendations and the 3 biggest risks.
