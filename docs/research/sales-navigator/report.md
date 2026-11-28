# How Sales Navigator Core works, for PHP outreach

AS_OF 2026-11-10. Subscription: Sales Navigator Core on the PHP Letitia LinkedIn account, SGD 146.78 a month plus 9% GST (SGD 159.99), bought 2026-11-10, renews 10 Dec. Evidence notes: `notes/task-a.md` (features), `notes/task-b.md` (limits and risk). Claim IDs are in `claims.jsonl`.

## What PHP gets and does not get

| Area | Core | Confidence |
|---|---|---|
| Search | All advanced lead and account filters, Boolean (AND, OR, NOT, quotes, brackets) [C1] | High (filters), Medium (exact filter list) |
| Useful filters | Company headcount, geography, function, seniority, years in role, changed jobs (90 days), posted on LinkedIn (30 days); account search adds hiring on LinkedIn, headcount growth, industry [C2] | Medium: secondary sources; confirm in the interface |
| Lists and alerts | Custom lead and account lists, saved searches with alerts, up to 10,000 saved leads/accounts, Relationship Map [C1] | High |
| InMail | 50 credits on the 1st of each month (UTC); up to 150 held; unused credits must be used within 90 days; a credit returns when the recipient replies within 90 days, "Not interested" and auto-replies included; credits can't be bought [C3] | High, original reopened |
| InMail size | 200-character subject, 1,900-character body; no bulk send [C4] | High |
| Open Profile | Messages to Open Profile members are free and use no credit [C5] | High |
| Connection notes | 200 characters; Premium removes the free account's 3-a-month cap on personalised notes; LinkedIn publishes no weekly request cap (community figure about 100 a week) [C6] | High (note), Low (weekly cap) |
| Not in Core | Buyer intent, TeamLink, Smart Links, shared lists, CSV book upload (Advanced); CRM sync (Advanced Plus); no tier exports lead lists to CSV [C7] | High |
| AI features | Whether Core has Account IQ, Lead IQ or message assist is not confirmed by LinkedIn [U1] | Unknown: check in the interface |

## The rule that shapes everything

LinkedIn's User Agreement 8.2 forbids "bots or other unauthorized automated methods to access the Services, add or download contacts, send or redirect messages", and software or browser plug-ins that "scrape or copy the Services, including profiles" [C8]. The penalty is restriction or closure of the account [C8]. Nothing exempts Sales Navigator.

For PHP this means: the agent may draft, rank and research; a person clicks send and does the searching inside Sales Navigator. Reading that rule as covering Claude driving Chrome to send is our interpretation, not LinkedIn's wording, but the account carries PHP's name, so the cautious reading wins. The engine's current Chrome-sent LinkedIn notes fall under the same rule.

## Fit for PHP's segment

- Singapore has about 5.5 million LinkedIn users (third-party estimate, October 2026) [C9]. There is no data on how many owner-led SMEs or their owners are active; small local firms are likely thinner on LinkedIn than on job portals. Treat coverage as something to measure in the first month.
- 50 InMails a month, refunded on reply, is roughly 2 a working day. Open Profile members cost nothing, so each search should be checked for them first.
- LinkedIn's own InMail data (recruiting, 2022): under 400 characters did 22% better, one-to-one sends 15% better than bulk, and Friday and Saturday did worse [C10]. Recruiter data: only the direction carries over.

## Cancelling

Admin Center, Purchases, cancel; access runs to the end of the paid month. Unused credits are lost and saved leads, accounts and messages are deleted, so record anything needed first [C11]. A refund is possible only within 7 days of the charge with no use, so about 17 Nov 2026 [C11].

## Open questions

- U1 AI features in Core.
- U2 Whether lead search (not only account search) has the "hiring on LinkedIn" filter.
- U3 Alert frequency options.
- U4 Whether Core is exempt from LinkedIn's commercial use search limit.

All four are answerable in the first session inside Sales Navigator.

## Method and limits

Two Sonnet research agents searched the web (official LinkedIn help and legal pages first); the lead reopened the User Agreement and the InMail credit page in the browser. The skill's `research_assets.py` and `provider_runs.py` checks were not run: they need `fcntl`, which Windows lacks. Agent notes were written from fetched pages summarised by a small model, so quote LinkedIn's live page before relying on exact wording beyond C3 and C8.
