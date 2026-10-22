# Solutions engineer memo: how each lane gets its prospects

Existing lane data and scripts are treated as zero. Source: report.md, as of 2026-10-22.

## bca-contractors (build first)

- **Sources:** three free government lists on data.gov.sg (BCA registered contractors, BCA licensed builders, HDB renovation contractors), plus ACRA's company list for the official name and whether the company is still live. All carry a licence that allows commercial use with attribution.
- **Collection:** fully automated download. No scraping, no terms risk.
- **Filters:** drop anything ACRA shows as deregistered or struck off; require a Singapore mobile (8 or 9 start); grade from mid level up. Match companies on UEN only. A name-only match goes to a person to confirm.
- **Ranking:** points. Higher BCA grade scores more, a licence expiring soon scores more, appearing on a second list scores more. Highest total is worked first. A visible scorecard, not a model, because PHP has no win history to learn from.
- **Refresh:** monthly, when ACRA updates. The BCA file's update rhythm is unknown (last changed 12 Jan 2026), so re-check it monthly.
- **Pool vs 5 a day:** supported. About 24,000 rows, roughly 42% with a mobile, leaves around 10,000 before the grade and live-status cuts. Even a few thousand covers 5 a day (about 1,250 a year) for years. The limit is research time, not supply.

## job-portals

- **Source:** MyCareersFuture ads for accounting roles. No official feed exists.
- **Collection:** assisted manual capture. The runner pastes or saves ads from the site into a sheet; the system then adds identity, evidence and de-duplication. No crawler until the terms are read.
- **Filters:** exclude recruitment agencies and ads for unnamed clients; exclude companies ACRA shows as deregistered; drop ads older than a fixed window (suggest 30 days, to be agreed). Grade does not apply.
- **Ranking:** points. Longer-open or reposted ads first (the lane's own rule), then fit between the duties and PHP's work, then freshness.
- **Refresh:** daily capture during the working session; expire ads on the window.
- **Pool vs 5 a day:** unproven. Nobody has counted how many distinct, non-agency, accounting-role employers appear each week, so I cannot confirm it. Test: capture by hand for one week and count qualifying employers. If under 25 a week, 5 a day will not hold.

## Verify first

1. **MyCareersFuture terms.** Reports say WSG's terms forbid caching and access outside the front end, but nobody opened the terms text. Read them in a browser or ask WSG in writing. Until cleared, the job lane stays manual.
2. **Phone numbers.** Check sole-proprietor and director mobiles against the Do Not Call registry before messaging. Have a Singapore lawyer review before scaling.
3. **BCA update rhythm** and data.gov.sg download limits.

## Recommendation

Make contractors the lane that proves the system; do not let the job lane's open question block it. Keep raw downloads untouched, one small database for identity and status, and calculate the control log from statuses rather than typing it.
