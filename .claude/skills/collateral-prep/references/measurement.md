# Measurement and runs

Read this at step 1, and again at steps 7–8. Record every run in the prospect's workings.md under **"Collateral run YYYY-MM-DD"**; the fields match contact-discovery's telemetry so both engines compare.

## Why

Feedback improves the engine between runs, so each run must be measurable and comparable. Measurement is a standing requirement of every run, but it never blocks production.

## Measuring usage

- Before substantive work, identify the host's available native usage telemetry.
- Where the host exposes a complete transcript, derive usage after the run from native per-message records and existing phase/tool boundaries. Do not add a model call at each checkpoint just to read a total. Record the phase boundary mapping and any ambiguous interval.
- Keep live readings only when they add what the transcript cannot recover. Where retrospective extraction is unavailable, capture cumulative native readings at meaningful boundaries without blocking production.
- Separate, where the records permit: orientation, identification, company/contact research, selling case, item research, ideation, brainstorm, plan, build, reviews and rework. Derive phase deltas from comparable counters; a coordinated phase can be measured as one phase without invented per-item splits.
- Record child-agent input/output/cache separately where available. Keep counter meanings, avoid double counting cumulative totals, check for final usage records, and mark partial counts incomplete.
- Report collateral completion separately from test-only reporting, and report missing or suspiciously incomplete fields.
- Usage is not monetary cost without verified rates and sufficient coverage; context-window size and account percentages are not billed usage.
- Record repairs made during the run as rework.
- Keep results in existing workings; do not create a usage register.
- Record actual values; write "not available" only with the reason.

## Capturing as you go

- **Clock stamps:** at each numbered step's start, get the shell time and append `HH:MM SGT — step name`; phase minutes come from these.
- **Running counts:** per phase, tally searches, pages opened and blocked, and scripts run and failed, updating at each step boundary.
- **Native counters:** read at step 7; handoff usage after step 8 saves the handoff.

## Fields

- **Run identity:** start/end time, model, lane, prospect slug.
- **Per phase** (measurement [1], identification [2], research [3], selling case and owner review [4], briefs [5], production chain by phase [6], pack check [7], handoff [8]): minutes, searches, pages opened, pages blocked (with sites), scripts run and failures.
- **Native usage:** as under Measuring usage; production separate from handoff.
- **Primary result:** pack complete per the step-7 pack check (yes/no); items produced.
- **Secondary:** revision rounds per item; owner corrections.
- **Quality gates (a failing run does not count):** an unresolved `[..]` placeholder or bracket slot in any item; a claim or figure without source; wrong company or person; an item declared complete that is not.
- **Diagnostics:** which research sources fed the selling case.
- **Cost:** only from observed counters with verified rates; otherwise "unknown".

## How runs work

- This skill is the reusable collateral task brief; use it unchanged across runs.
- The launch prompt is the operator's fixed request, the same for production and trial runs. It includes independent identification, so it needs no prospect field or test coaching.
- The engine is the repository skills, the rules they reference and the tools. Feedback changes the engine between runs; it does not become coaching in the next prompt.
- A handoff about cleanup, earlier mistakes or experiments is not the production prompt. Standing approval points stay part of the engine.
- Use existing records for deduplication and research, and disclose reuse rather than present it as new work.
- Repeating a run on the same prospect and sources better isolates an engine change; a different prospect checks generalisation but is not a clean causal comparison. These are limits on interpretation, not gates.
