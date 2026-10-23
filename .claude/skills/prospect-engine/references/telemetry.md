# Telemetry

Read this at the start of the run, then follow it through; step 3 adds the native counters and step 5 the handoff usage. Record every run in `lanes/<lane>/reports/prospect-engine-workings.md` under **"Prospect engine run YYYY-MM-DD HH:MM — <job>"**. The fields match contact-discovery's and collateral-prep's, so the three components compare.

## Why

The engine's promise is that scripts do the data work and a model touches only the leftovers. Each run must show whether that held: how long the scripts took, how many items went to a model, and what the run cost. The first measured run is the baseline.

Record actual values; never estimate. Write "not available" only when a value is truly unobtainable, and give the reason. Missing telemetry never blocks the job; do not install a collector or buy a tool for measurement.

## Capturing as you go

- **Clock at each step start.** Get the time from the shell (`Get-Date -Format 'HH:mm'`) and append `HH:MM SGT — step name`. Record the end time the same way.
- **Script counts.** The refresh appends its counts and seconds to `run-telemetry.csv` in the lane folder; point to those rows rather than copy them. The other scripts write no telemetry row, so record their seconds from the clock stamps.
- **Model leftovers.** Count items sent to a model per leftover job, the tier used, and how many came back with an answer.
- **Native counters at the end.** After review, read whatever the host exposes (a session-usage or `/cost`-style readout, subagent usage in agent results). Record what each counter means. If none is reachable, write "not available" with the reason.

## Fields

- **Run identity:** start and end time (SGT), host, model, lane, job(s) asked for, settings `approved:` line.
- **Per step** (lane check [1], each job [2], review [3], return [4], handoff [5]): minutes; scripts run and failed; for a refresh, the `run-telemetry.csv` rows it wrote.
- **Leftovers:** items sent to a model and answered, per job; items asked of the runner.
- **Primary result:** by job — companies added, updated or merged, or "not due" with the next due date (refresh); new picks, picks still waiting, picks kept and skipped, their digital presence scores, folders created (pick); status written (outcome); the control-log totals and projection (control log).
- **Unresolved:** ads without an employer, companies without a website, open "same company?" questions.
- **Quality gates (a failing run does not count):** a file in the record edited outside a script; an owner-reported status written without a read-back; a send or reply made.
- **Native usage:** input, output and cache counters separately, with meaning and parent/child attribution; job work separate from handoff/reporting. Never add a model call just to read a counter.
- **Cost:** only from observed counters with verified rates; otherwise "unknown".
