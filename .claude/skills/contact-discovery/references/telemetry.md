# Telemetry

Read this at step 0, then follow it through the run; step 5 records the fields and step 6 adds the native counters after review. Record every run in the prospect's workings.md under **"Contact run YYYY-MM-DD"**.

## Why

The goal is less avoidable effort per credible, distinct useful route, without losing source coverage or contact quality. Mobiles found per prospect is the primary output; raw contact counts and token totals alone cannot show improvement. The first instrumented run is the baseline; earlier contact research is prior evidence, not an equivalent run.

Record actual values; never estimate. Write "not available" only when a value is truly unobtainable, and give the reason (for example, "host exposes no token counter"). Missing telemetry never blocks research; do not install a collector or buy a tool for measurement.

## Capturing as you go

Values reconstructed after the run are guesses, so capture them live:

- **Clock at each phase start.** At step 0 and at the start of each later phase, get the time from the shell (`date` in Bash, `Get-Date` in PowerShell) and append it to workings.md as `HH:MM SGT — phase name`. Record the end time the same way. Minutes per phase come from these stamps.
- **Running counts.** Keep a tally per phase of searches run and pages opened (and pages blocked), updating it in workings.md at each phase boundary rather than counting from memory at the end.
- **Native counters at the end.** After review, read whatever the host exposes: session usage or cost tools (for example a session-usage or `/cost`-style readout), subagent usage reported in agent results, or the native transcript log. Record what each counter means. If none is reachable, write "not available" with the reason.

## Fields

- **Run identity:** start and end time (SGT), host, model, agents and tools used, prospect slug, lane, governing document paths, logins and earlier source work reused, and contacts.md baseline counts (mobiles, other phones, emails, LinkedIn people). Note any change to the method or tool access since the last run. Do not copy standing documents into the log.
- **Access (step 0):** Chrome connected yes/no, LinkedIn logged in yes/no, Facebook logged in yes/no, minutes waiting for the user, logins attempted by the agent (should be 0).
- **Per phase** (identity [1], company/people search [2, 2b], LinkedIn [2a], key-person pass [2c], email inference and checks [3], number ownership [3a], consolidation [4–5], review and return [6–7], test reporting [8]): minutes; searches run; pages opened; pages blocked (403, CAPTCHA, login wall) with site names; repeated or failed attempts and why; credits or charges shown. Record actual phases, not invented boundaries; link native transcript evidence where accessible.
- **Native usage:** input, output and cache counters separately, with their meaning, model and parent/child attribution. Prefer extraction from complete native logs after the run; never add a model call just to read a counter. Separate cumulative from incremental values, avoid double counting, mark gaps, and do not infer tokens from word counts or account percentages. Report production separately from handoff/reporting. Handoff/reporting usage (step 8) is read after saving the handoff and added to the Telemetry, or marked not available.
- **Primary result:** new Singapore mobiles tied to the company or a related person (published / inferred split), against the baseline.
- **Secondary results:** new other phones; new emails by label (published-exact, pattern-supported-N, dns-valid-only, rejected); new named LinkedIn people, and how many are owner, director, manager, accounts, finance or compliance; related parties chased and profiles actually read. Count new routes separately from stronger evidence for an existing route; a named route is not automatically a decision-maker. Refer to contacts.md for values rather than copy them.
- **Quality gates (a run that fails these does not count):** a route tied to the wrong company or person; one number counted twice; an inferred item labelled published; incomplete access called exhaustive. Also record unsupported claims or stale statuses found and repaired, and owner assessment when given. No invented quality score or savings percentage.
- **Effort:** user interventions (count and reason), rework after review.
- **Cost:** only from observed credits/charges, or from sufficient native counters with verified rates; otherwise "unknown".
- **Diagnostics:** which source produced each new mobile (own site, page code, directory, open dataset, social, LinkedIn, sister site), so the most productive sources can be ranked across runs.

## Comparing runs

Later comparisons use a matched prospect/source snapshot or explain baseline, reuse and access differences; changing prospects tests usefulness across cases, not causal savings. A lower cost that drops useful people or routes is not a win. Do not change the method during a baseline run; one run never changes the method by itself, and recommendations go to review afterwards.
