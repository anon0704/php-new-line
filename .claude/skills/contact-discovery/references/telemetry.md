# Telemetry

Read this at step 5. Record every run in the prospect's workings.md under **"Contact run YYYY-MM-DD"**.

## Why

The goal is less avoidable effort per credible, distinct useful route, without losing source coverage or contact quality. Mobiles found per prospect is the primary output; raw contact counts and token totals alone cannot show improvement. The first instrumented run is the baseline; earlier contact research is prior evidence, not an equivalent run.

Record actual values; write "not available" rather than estimate. Missing telemetry never blocks research; do not install a collector or buy a tool for measurement.

## Fields

- **Run identity:** start and end time (SGT), host, model, agents and tools used, prospect slug, lane, governing document paths, logins and earlier source work reused, and contacts.md baseline counts (mobiles, other phones, emails, LinkedIn people). Note any change to the method or tool access since the last run. Do not copy standing documents into the log.
- **Access (step 0):** Chrome connected yes/no, LinkedIn logged in yes/no, minutes waiting for the user, logins attempted by the agent (should be 0).
- **Per phase** (identity, company/people search, LinkedIn, email inference and checks, number ownership, consolidation, review, test reporting): minutes; searches run; pages opened; pages blocked (403, CAPTCHA, login wall) with site names; repeated or failed attempts and why; credits or charges shown. Record actual phases, not invented boundaries; link native transcript evidence where accessible.
- **Native usage:** input, output and cache counters separately, with their meaning, model and parent/child attribution. Prefer extraction from complete native logs after the run; never add a model call just to read a counter. Separate cumulative from incremental values, avoid double counting, mark gaps, and do not infer tokens from word counts or account percentages. Report production separately from handoff/reporting.
- **Primary result:** new Singapore mobiles tied to the company or a related person (published / inferred split), against the baseline.
- **Secondary results:** new other phones; new emails by label (published-exact, pattern-supported-N, dns-valid-only, rejected); new named LinkedIn people, and how many are owner, director, manager, accounts, finance or compliance; related parties chased and profiles actually read. Count new routes separately from stronger evidence for an existing route; a named route is not automatically a decision-maker. Refer to contacts.md for values rather than copy them.
- **Quality gates (a run that fails these does not count):** a route tied to the wrong company or person; one number counted twice; an inferred item labelled published; incomplete access called exhaustive. Also record unsupported claims or stale statuses found and repaired, and owner assessment when given. No invented quality score or savings percentage.
- **Effort:** user interventions (count and reason), rework after review.
- **Cost:** only from observed credits/charges, or from sufficient native counters with verified rates; otherwise "unknown".
- **Diagnostics:** which source produced each new mobile (own site, page code, directory, open dataset, social, LinkedIn, sister site), so the most productive sources can be ranked across runs.

## Comparing runs

Later comparisons use a matched prospect/source snapshot or explain baseline, reuse and access differences; changing prospects tests usefulness across cases, not causal savings. A lower cost that drops useful people or routes is not a win. Do not change the method during a baseline run; one run never changes the method by itself, and recommendations go to review afterwards.
