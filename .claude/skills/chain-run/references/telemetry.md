# Telemetry

One file per lane: `lanes/<lane>/reports/chain-telemetry.csv`. Only `Add-ChainTelemetry` writes it, one row per stage per prospect, from what the stage subagent returns. No other run record, no handoff note.

| Column | Value |
|---|---|
| `run` | the run id, `YYYY-MM-DD-HHMM` |
| `time` | when the row was written (set by the script) |
| `key` | the prospect's register key |
| `stage` | `contact-discovery`, `collateral-prep`, `review`, `approval` or `send-handoff` |
| `minutes` | the stage's wall time |
| `tokens` | the stage's token use; 0 when the host does not expose it |
| `subskills` | the sub-skills that actually ran, separated by `;` |
| `result` | `ok`, or the reason the stage failed or the item was held back |

Record actual values. Missing telemetry never blocks a run.
