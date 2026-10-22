# Research brief: cost-efficient prospect collection (Singapore)

**As of 2026-10-22.** Sources are linked with retrieval/effective dates where the publisher states them.

---

## Bottom line

The cheapest reliable design is a **deterministic Python (or similar) pipeline on the Windows box**: HTTP downloads, local **DuckDB/SQLite** for ~2.1M ACRA rows, daily MyCareersFuture JSON pulls, rule-based name normalization and UEN joins, hash-based duplicate detection, and **CSV/register writes from code—not from an LLM**. Use a **small paid API model only for the minority of ads where structured fields do not give the hiring employer, with **batch APIs + prompt caching**. Use **Claude Code and Cursor to build and debug** the pipeline, not as the production runtime. **Do not use browsing agents** for data.gov.sg or MyCareersFuture; both expose machine-friendly endpoints.

---

## What each task needs (model or not)

| Task | Model needed? | Rationale |
|------|----------------|-----------|
| Download data.gov.sg CSVs (ACRA, BCA, HDB, etc.) | **No** | Direct CSV download and/or `datastore_search` API ([ACRA entities](https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view), last updated **14 Oct 2026**; [BCA contractors](https://data.gov.sg/datasets/d_dcda79be4aded5f9e769b8e23ff69b47/view), last updated **12 Jan 2026**). |
| Download MyCareersFuture ads | **No** | Public JSON backend at `api.mycareersfuture.gov.sg/v2/jobs` with pagination (e.g. `limit` up to 100); unofficial but widely used ([mcpf-adapter caveat](https://github.laiyagushi.com/nurazhardotcom/mcpf-adapter)). |
| Parse / normalize company names | **No** (rules + index) | Strip legal suffixes (PTE, LTD, PRIVATE LIMITED), punctuation, and whitespace; optional blocking keys (first token, postal code). Fuzzy match only for unresolved rows ([multi-stage matching pattern](https://etinginfrati.com/company-matching/)). UEN is the authoritative key when present ([Bizfile entity search](https://www.bizfile.gov.sg/apimarketplace/data-api/eiq/entity-directory-search)). |
| Match on UEN | **No** | Equality join to ACRA `uen` ([~2.1M rows](https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view)). |
| Detect duplicate ad text | **No** | Normalize HTML→text, collapse whitespace, **SHA-256** for exact dupes; **MinHash/SimHash** for near-dupes. No model required. |
| Hiring employer vs recruiter | **Usually no** | Third-party MCF documentation describes structured **`postedCompany` vs `hiringCompany`** (and UENs); ~**1 in 10** jobs agency-posted ([Apify scrapyx notes](https://apify.com/scrapyx/mycareersfuture-jobs-scraper)). **Unverified** against an official MCF OpenAPI spec—validate on your accounting filter in dev. |
| Extract employer from ad text | **Sometimes** | Regex/heuristics first (“on behalf of”, “our client”, bold headers). LLM only when `hiringCompany` is empty **and** heuristics fail. |
| Fill CSV register + status counts | **No** | `pandas`/`csv` + SQL `GROUP BY`; LLM-written rows risk fabrication ([CrewAI extraction hallucination thread](https://community.crewai.com/t/issue-llm-hallucination-in-structured-data-extraction-crewai/4651); [tabular distortion study](https://arxiv.org/html/2601.05009)). |

---

## Three approaches compared

### (1) Plain scripts (recommended core)

- **Cost:** compute + electricity on one Windows machine; **$0** inference.
- **Fit:** All downloads, ACRA index build, UEN joins, dedupe, register merge, status rollups.
- **Throughput:** MCF ~few hundred ads/day is trivial; monthly ACRA refresh is one ~223 MB CSV ([ACRA dataset page](https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view)).

### (2) Cheap models for free-text only

Use **structured JSON output** (one ad per call), **temperature 0**, validate against source substring (SafePassage-style grounding: [arxiv 2510.00276](https://arxiv.org/html/2510.00276v1)).

**List prices (USD per 1M tokens), official pages:**

| Model | Input | Output | Batch input / output (where listed) | Source date |
|-------|-------|--------|-------------------------------------|-------------|
| **Claude Haiku 5.5** (≤100K prompt) | $0.10 | $0.50 | $0.05 / $0.25 | [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing); PDF effective **2026-10-07** |
| **GPT-4o mini** | $0.15 | $0.60 | $0.075 / $0.30 | [OpenAI pricing](https://developers.openai.com/api/docs/pricing) |
| **GPT-5 nano** | $0.05 | $0.40 | $0.025 / $0.20 | [GPT-5 nano model page](https://developers.openai.com/api/docs/models/gpt-5-nano) |
| **Gemini 2.5 Flash-Lite** | $0.10 | $0.40 | $0.05 / $0.20 | [Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing); [Google blog](https://developers.googleblog.com/gemini-25-flash-lite-is-now-stable-and-generally-available/) |
| **Gemini 3.6/3.8 Flash** (intro tier) | $0.75 | $3.75 | Flex/batch ~half | [Gemini API pricing](https://ai.google.dev/gemini-api/docs/pricing) through **2026-12-31** |

Haiku batch: [Message Batches API — 50% off](https://platform.claude.com/docs/en/build-with-claude/batch-processing).

### (3) LLM agents browsing pages

- **Cost:** Multi-turn loops, large page context, tool overhead—often **10×–100×** vs one-shot extraction per ad (**unverified** multiplier; directionally consistent with agent vs single-call design).
- **Reliability:** Worse for tabular/register writes (duplicate/missing rows: [docling issue #3401](https://github.com/docling-project/docling/issues/3401)).
- **Unnecessary** when JSON/CSV endpoints exist ([data.gov.sg](https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view), [MCF v2 jobs](https://orbtop.com/actors/mycareersfuture-jobs-scraper/)).

---

## Token cost per 1,000 ads (cheap models)

**Assumptions (state these in your runbook):**

- Per ad: **~600 tokens** ad text (HTML stripped) + **~400 tokens** fixed prompt (system + schema) + **~80 tokens** JSON output.
- **1,000 ads → ~1.0M input + ~0.08M output** if every ad hits the model.
- With **prompt caching** on the fixed prefix, repeated runs approach **~0.6M input + 0.08M output** per 1,000 ads on providers that bill cache reads cheaply (e.g. Haiku cache read **$0.01/MTok** per [Anthropic pricing](https://platform.claude.com/docs/en/about-claude/pricing)).

**Estimated API cost per 1,000 ads (all ads need LLM; standard not batch):**

| Model | Rough $/1,000 ads | Calculation |
|-------|-------------------|-------------|
| **GPT-5 nano** | **~$0.08** | 1.0×$0.05 + 0.08×$0.40 |
| **Claude Haiku 5.5** | **~$0.14** | 1.0×$0.10 + 0.08×$0.50 |
| **Gemini 2.5 Flash-Lite** | **~$0.13** | 1.0×$0.10 + 0.08×$0.40 |
| **GPT-4o mini** | **~$0.20** | 1.0×$0.15 + 0.08×$0.60 |

**With batch (~50% off)** ([Anthropic batches](https://platform.claude.com/docs/en/build-with-claude/batch-processing), [OpenAI batch table](https://developers.openai.com/api/docs/pricing)): roughly **half** the above—for overnight jobs.

**Realistic for your workflow:** if structured `hiringCompany` covers most agency posts (~90% per [scrapyx](https://apify.com/scrapyx/mycareersfuture-jobs-scraper)) and heuristics cover half of the rest, **~5% LLM** → **~$0.004–$0.01 per 1,000 ads** on GPT-5 nano batch (**unverified** until you measure on your accounting corpus).

**Scale check:** ~300 ads/day × 30 ≈ **9,000 ads/month** → even **100% LLM at Haiku standard** ≈ **~$1.30/month** inference; the dominant cost is engineering time, not tokens—unless you use agents or subscription quotas for production.

---

## Batching and caching (cost control)

1. **Tier-0 deterministic** → only enqueue `needs_llm=1`.
2. **Cache LLM results** by `hash(normalized_description + job_id)` in SQLite.
3. **Batch API** for nightly queues ([Anthropic](https://platform.claude.com/docs/en/build-with-claude/batch-processing); Gemini batch/Flex in [pricing tables](https://ai.google.dev/gemini-api/docs/pricing)).
4. **Prompt caching** for identical system prompts ([Haiku 5.5 cache read $0.01/MTok](https://platform.claude.com/docs/en/about-claude/pricing)).
5. **Multi-ad batching in one request** only with strict per-`job_id` JSON schema; validate row count equals input count ([hub.llmnet.nl on table extraction risks](https://hub.llmnet.nl/en/modellen-kiezen-voor-data-extractie-uit-tabellen-en-csv)).
6. **ACRA index:** build once per monthly drop; do not send 2.1M rows to a model.

---

## Claude Code subscription vs Cursor vs API billing

### Claude Code (Pro/Max, no API key)

- Shares **rolling 5-hour session + weekly limits** with Claude chat ([Help Center](https://support.claude.com/en/articles/11145838-use-claude-code-with-your-pro-or-max-plan), [claude.com pricing FAQ](https://claude.com/pricing?mode=code)).
- **Not metered per token** in-product, but **heavy agent/subagent use burns the same pool**; no fixed “messages per day” ([pricing FAQ](https://claude.com/pricing?mode=code)).
- **Max monthly API credits do not apply inside Claude Code** ([Help Center](https://support.claude.com/en/articles/11145838-use-claude-code-with-your-pro-or-max-plan)).
- Stray **`ANTHROPIC_API_KEY` switches to API billing** ([continuumcode.ai guide](https://continuumcode.ai/guides/claude-rate-limit-explained/)).
- Subagents: separate requests, **same usage limits**; set `model: haiku` or `CLAUDE_CODE_SUBAGENT_MODEL` for cheaper dev tasks ([subagents docs](https://code.claude.com/docs/en/sub-agents)).

**Production daily cron on subscription:** poor fit—quota is opaque and shared with interactive work.

### Cursor subscription

- Usage is a **weekly pool**, consumption varies by model/tokens—not a fixed agent-request count ([Cursor usage limits](https://cursor.com/help/models-and-usage/usage-limits), [models & pricing](https://cursor.com/docs/models-and-pricing)).
- **BYOK on individual plans does not count toward included usage** ([usage limits](https://cursor.com/help/models-and-usage/usage-limits))—good for **dev** with a small API key, bad as “free” production inference.
- Legacy Pro had separate API pools ([Feb 2026 blog](https://cursor.com/blog/increased-agent-usage)); confirm your plan type in dashboard.

### Pay-per-use API (recommended for LLM steps)

- **Predictable** $/1,000 ads; **batch + cache**; no competition with chat.
- Start tier **$500/month spend cap** on new orgs ([rate limits doc](https://platform.claude.com/docs/en/api/rate-limits))—still far above this workload.

**Division of labor:** Claude Code + Cursor to author/review scripts; **Windows Task Scheduler + Python** to run; **optional low-tier API key** only for the exception queue.

---

## Known pitfalls

| Pitfall | Effect | Mitigation |
|---------|--------|------------|
| Agent fills CSV from memory | Phantom rows, wrong UENs | Code writes rows; LLM returns JSON only; diff against source |
| Running production in Claude Code/Cursor agents | Quota blowups, non-reproducible runs | Git + scheduled script + logs |
| Ignoring MCF `hiringCompany` | Paying for solved problem | Field-first logic ([scrapyx](https://apify.com/scrapyx/mycareersfuture-jobs-scraper)) |
| Fuzzy name match without UEN | False merges | UEN-first; fuzzy only with threshold + manual queue |
| MCF as stable public API | Schema/rate-limit breaks | Versioned client, backoff ([mcpf-adapter](https://github.laiyagushi.com/nurazhardotcom/mcpf-adapter)) |
| Opus/Sonnet subagents for bulk extract | 20–50× token cost vs Haiku | `haiku` / API nano for extraction subagents ([subagents](https://code.claude.com/docs/en/sub-agents)) |
| Pasting 2.1M ACRA into chat | Context cost, nonsense | Local DB only ([ACRA CSV](https://data.gov.sg/datasets/d_3f960c10fed6145404ca7b821f263b87/view)) |

---

## Ranked recommendation by task

| Task | #1 | #2 | #3 |
|------|----|----|-----|
| data.gov.sg monthly sync | Python `requests` + hash skip re-download | `datastore_search` incremental | — |
| MCF daily pull | `requests` + category/search filters | — | Browser/agent |
| Parse/normalize names | Rule-based + ACRA lookup table | RapidFuzz on unmatched | LLM normalize |
| UEN match | Exact join | Normalized name → UEN map | Bizfile API (paid per call) ([Bizfile](https://www.bizfile.gov.sg/apimarketplace/data-api/eiq/entity-directory-search)) |
| Duplicate ads | Hash + SimHash | — | LLM “same ad?” |
| Hiring employer | `hiringCompany` / `hiringCompanyUen` | Regex/heuristics | Haiku 5.5 or GPT-5 nano batch |
| CSV register + statuses | Python/SQL upsert | — | Agent “update spreadsheet” |
| **Building/maintaining pipeline** | Claude Code (`haiku` subagents) + Cursor | — | Opus for everything |

---

## Never do this

1. **LLM agent browsing** data.gov.sg or MyCareersFuture when HTTP/JSON suffices.
2. **Let an agent append rows to the production register** without deterministic merge keys (`job_id`, UEN).
3. **Run daily production scrapes through Claude Code/Cursor chat** on subscription quotas.
4. **Send the full ACRA file to a model** for matching (use local DB).
5. **Default subagents to Opus/Sonnet** for bulk classification/extraction ([subagents](https://code.claude.com/docs/en/sub-agents)).
6. **Trust duplicate detection to paraphrase LLM judgments** without normalized hashing.
7. **Leave `ANTHROPIC_API_KEY` in the environment** on a machine meant to use subscription-only ([continuumcode guide](https://continuumcode.ai/guides/claude-rate-limit-explained/)).
8. **Rely on Apify/third-party field names** without one-time validation against live `v2/jobs` JSON (**unverified** for your accounting slice).

---

## Suggested target architecture (one machine)

```mermaid
flowchart LR
  subgraph ingest [Ingest - no LLM]
    DG[data.gov.sg CSVs]
    MCF[MCF v2 jobs API]
  end
  subgraph store [Local store]
    DB[(DuckDB/SQLite)]
  end
  subgraph transform [Transform - no LLM]
    NORM[name rules]
    UEN[UEN join]
    DED[hash/SimHash]
  end
  subgraph llm [Optional API]
    Q[exception queue]
    BATCH[Batch Haiku or GPT-5 nano]
  end
  REG[prospect_register.csv]
  DG --> DB
  MCF --> DB
  DB --> NORM --> UEN --> DED --> REG
  DED --> Q --> BATCH --> REG
```

---

## Unverified / validate locally

- Share of **accounting** ads that are agency-posted with empty `hiringCompany`.
- Official MCF documentation for `hiringCompany` (third-party scrapers only in search results).
- Your **exact** Claude Pro/Max and Cursor plan tier and remaining weekly pool.
- **HDB renovation contractors** dataset ID/update cadence (not fetched in this brief; treat like BCA/ACRA CSV pattern on [data.gov.sg](https://data.gov.sg)).
- Agent vs single-call **cost multiplier** for your prompts (measure with API usage dashboards).

If you want a follow-up, a minimal **exception-only** prompt schema and validation rules for recruiter ads can be sketched without touching production code.
