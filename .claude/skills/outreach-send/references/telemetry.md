# Telemetry

Record every run in `lanes/<lane>/reports/outreach-send-workings.md` under **"Outreach send run YYYY-MM-DD HH:MM — <job>"**, with the same fields as the prospect engine's run record so the components compare. Record actual values; write "not available" with the reason only when a value cannot be had. Missing telemetry never blocks a send.

- **Run identity:** start and end time (SGT, from `Get-Date -Format 'HH:mm'`), host, model, lane, job.
- **Per step:** minutes; scripts run and failed.
- **Result:** items queued with their times, sent, failed, unknown or refused per channel, with the reason for each refusal; today's count against the cap of 27.
- **Chrome:** sends made, and any CAPTCHA, sign-in or page that stopped one.
- **Quality gates (a failing run does not count):** a send outside the scripts; outbox text that differs from the pack item; a retry of an unknown send.
- **Native usage:** input, output and cache counters with what each means. Cost only from observed counters; otherwise "unknown".
